-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import SoftwareFoundation.«02_PLF».ch07_Stlc
import SoftwareFoundation.«02_PLF».ch05_Smallstep
import SoftwareFoundation.«02_PLF».Support.LF.CustomTactics

import SoftwareFoundation.«02_PLF».Support.SFLCompat

--  # References: Typing Mutable References
-- # References: 가변 참조의 타입

--  Up to this point, we have considered a variety of *pure* language
--  features, including functional abstraction, basic types such as numbers
--  and booleans, and structured types such as records and variants. These
--  features form the backbone of most programming languages — including
--  purely functional languages such as Haskell and "mostly functional"
--  languages such as ML, as well as imperative languages such as C and
--  object-oriented languages such as Java, C#, and Scala.
-- 지금까지 함수 추상화, 수와 불리언 같은 기본 타입, 레코드와 변형 타입 같은 구조화된 타입을 비롯해
-- 여러 *순수한* 언어 기능을 살펴보았다. 이 기능들은 Haskell 같은 순수 함수형 언어와 ML 같은
-- ‘대체로 함수형인’ 언어부터 C 같은 명령형 언어와 Java, C#, Scala 같은 객체 지향 언어까지 대부분의
-- 프로그래밍 언어에서 뼈대를 이룬다.
--
--  Most practical languages also include various *impure* features that
--  cannot be described in the simple semantic framework we have used so
--  far. In particular, besides just yielding results, computation in these
--  languages may assign to mutable variables (reference cells, arrays,
--  mutable record fields, etc.); perform input and output to files,
--  displays, or network connections; make non-local transfers of control
--  via exceptions, jumps, or continuations; engage in inter-process
--  synchronization and communication; and so on. In the literature on
--  programming languages, such "side effects" of computation are
--  collectively referred to as *computational effects*.
-- 실용 언어 대부분에는 지금까지 사용한 단순한 의미론으로 설명하기 어려운 *비순수* 기능도 있다.
-- 계산은 결과를 내는 것 외에도 가변 변수(참조 셀, 배열, 가변 레코드 필드 등)에 값을 대입하거나,
-- 파일이나 화면, 네트워크 연결을 통해 입출력을 수행할 수 있다. 예외, 점프, 계속(continuation)을
-- 통해 멀리 떨어진 곳으로 제어를 넘기기도 하고, 프로세스끼리 동기화하거나 통신하기도 한다.
-- 프로그래밍 언어 문헌에서는 계산의 이런 ‘부수 효과’를 통틀어 *계산 효과*라고 한다.
--
--  In this chapter, we'll see how one sort of computational effect —
--  mutable references — can be added to the calculi we have studied. The
--  main extension will be dealing explicitly with a *store* (or *heap*)
--  and *pointers* that name store locations. This extension is fairly
--  straightforward to define; the most interesting part is the refinement
--  we need to make to the statement of the type preservation theorem.
-- 이 장에서는 앞서 살펴본 계산 체계에 계산 효과의 한 종류인 가변 참조를 추가한다. 이를 위해
-- *저장소*(또는 *힙*)와 저장 위치를 가리키는 *포인터*를 명시적으로 다룬다. 확장 자체를 정의하기는
-- 비교적 쉽다. 흥미로운 부분은 타입 보존 정리의 명제를 어떻게 다듬어야 하는가다.

--  ## Definitions
-- ## 정의

--  Pretty much every programming language provides some form of assignment
--  operation that changes the contents of a previously allocated piece of
--  storage. (Lean is a rare exception!)
-- 거의 모든 프로그래밍 언어는 이미 할당한 저장 공간의 내용을 바꾸는 대입 연산을 제공한다. (Lean은
-- 드문 예외다!)
--
--  In some languages — notably ML and its relatives — the mechanisms for
--  name binding and those for assignment are kept separate. We can have a
--  variable `x` whose *value* is the number `5`, or we can have a variable
--  `y` whose value is a *reference* (or *pointer*) to a mutable cell whose
--  current contents is `5`. These are different things, and the difference
--  is visible to the programmer. We can add `x` to another number, but not
--  assign to it. We can use `y` to assign a new value to the cell that it
--  points to (by writing `y:=84`), but we cannot use `y` directly as an
--  argument to an operation like `+`. Instead, we must explicitly
--  *dereference* it, writing `!y` to obtain its current contents.
-- ML과 그 계열 언어에서는 이름을 값에 묶는 일과 값을 대입하는 일을 구분한다. 변수 `x`의 *값*이 수
-- `5`일 수도 있고, 변수 `y`의 값이 현재 `5`를 담은 가변 셀에 대한 *참조*(또는 *포인터*)일 수도
-- 있다. 프로그래머는 둘을 다르게 다룬다. `x`를 다른 수에 더할 수는 있지만 그 자리에 새 값을 대입할
-- 수는 없다. `y:=84`처럼 쓰면 `y`가 가리키는 셀에 새 값을 대입할 수 있다. 반면 `+` 같은 연산의
-- 인자로는 `y`를 바로 넘길 수 없다. 현재 내용을 얻으려면 `!y`라고 써서 명시적으로 *역참조*해야
-- 한다.
--
--  In most other languages — in particular, in all members of the C
--  family, including Java — *every* variable name refers to a mutable
--  cell, and the operation of dereferencing a variable to obtain its
--  current contents is implicit.
-- 이와 달리 다른 언어 대부분에서는, 특히 Java를 비롯한 모든 C 계열 언어에서는 *모든* 변수 이름이
-- 가변 셀을 가리킨다. 변수에서 현재 내용을 읽을 때 역참조는 암묵적으로 일어난다.
--
--  For purposes of formal study, it is useful to keep these mechanisms
--  separate. The development in this chapter will closely follow ML's
--  model. Applying the lessons learned here to C-like languages is a
--  straightforward matter of collapsing some distinctions and rendering
--  some operations such as dereferencing implicit instead of explicit.
-- 형식적으로 연구할 때는 두 연산을 구분하는 편이 편리하다. 이 장에서는 ML의 모델을 충실히 따른다.
-- 여기서 배운 결과를 C 계열 언어에 적용하기는 쉽다. 몇 가지 구분을 합치고 역참조 같은 연산을
-- 암묵적으로 처리하면 된다.

--  ### Syntax
-- ### 구문

--  In this chapter, we study adding mutable references to the simply-typed
--  lambda calculus with natural numbers.
-- 이 장에서는 자연수를 갖춘 단순 타입 람다 계산에 가변 참조를 추가한다.

namespace STLCRef

open scoped MyGetElem

--  The basic operations on references are *allocation*, *dereferencing*,
--  and *assignment*.
-- 참조에 대한 기본 연산은 *할당*, *역참조*, *대입*이다.
--  - To allocate a reference, we use the `ref` operator, providing an
--    initial value for the new cell.
-- - 참조를 할당하려면 `ref` 연산자에 새 셀의 초깃값을 준다.
--
--    For example, `ref 5` creates a new cell containing the value `5` and
--    reduces to a reference to that cell.
-- 예를 들어 `ref 5`는 값 `5`를 담은 새 셀을 만들고 그 셀을 가리키는 참조로 축약된다.
--
--  - To read the current value of this cell, we use the dereferencing
--    operator `!`.
-- - 셀의 현재 값을 읽을 때는 역참조 연산자 `!`를 사용한다.
--
--    For example, `!(ref 5)` reduces to `5`.
-- 예를 들어 `!(ref 5)`는 `5`로 축약된다.
--
--  - To change the value stored in a cell, we use the assignment operator.
-- - 셀에 저장된 값을 바꿀 때는 대입 연산자를 사용한다.
--
--    If `r` is a reference, `r := 7` will store the value `7` in the cell
--    referenced by `r`.
-- `r`이 참조이면 `r := 7`은 `r`이 가리키는 셀에 값 `7`을 저장한다.

--  ### Types
-- ### 타입

--  We start with the simply typed lambda calculus over the natural
--  numbers. Besides the base natural-number type and arrow types, we add
--  two more types to deal with references. First, we need the *unit type*,
--  which we will use as the result type of an assignment operation. We
--  then add *reference types*.
-- 자연수를 갖춘 단순 타입 람다 계산에서 시작한다. 기본 타입인 자연수 타입과 화살표 타입에 더해
-- 참조를 다룰 타입 두 가지를 추가한다. 먼저 대입 연산의 결과 타입으로 사용할 *유닛 타입*이
-- 필요하다. 여기에 *참조 타입*을 추가한다.
--
--  If `τ` is a type, then `Ref τ` is the type of references to cells
--  holding values of type `τ`.
-- `τ`가 타입이면 `Ref τ`는 타입이 `τ`인 값을 담는 셀에 대한 참조 타입이다.

--  τ ::= Nat
--      | Unit
--      | τ → τ
--      | Ref τ

inductive Ty : Type :=
  | nat : Ty
  | unit : Ty
  | arrow : Ty → Ty → Ty
  | ref : Ty → Ty

--  ### Terms
-- ### 항

--  Besides the usual variables, abstractions, applications, terms related
--  to natural numbers, and `unit`, we need four more sorts of terms to
--  handle mutable references:
-- 기존의 변수, 추상화, 적용, 자연수 관련 항, `unit`에 더해 가변 참조를 다룰 네 종류의 항이
-- 필요하다.

--  t ::= ref t     (reference)
--      | ! t       (dereference)
--      | t := t    (assignment)
--      | l         (location)

inductive Tm  : Type :=
  -- STLC with numbers:
-- 수를 갖춘 STLC
  | var    : String → Tm
  | app    : Tm → Tm → Tm
  | abs    : String → Ty → Tm → Tm
  | const  : Nat → Tm
  | succ    : Tm → Tm
  | pred    : Tm → Tm
  | mult    : Tm → Tm → Tm
  | ite0  : Tm → Tm → Tm → Tm
  -- New terms:
-- 새로 추가하는 항
  | unit   : Tm
  | ref    : Tm → Tm
  | deref  : Tm → Tm
  | assign : Tm → Tm → Tm
  | loc    : Nat → Tm

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation)
-- 다음 표기법의 세부 구현은 건너뛰어도 된다.
scoped syntax:max num : stlcTm
scoped syntax:60 stlcTm:60 " * " stlcTm:61 : stlcTm
scoped syntax:50 "if0 " stlcTm:51 " then " stlcTm:50 " else " stlcTm:50 : stlcTm

scoped syntax:60 stlcTm:60 " := " stlcTm:61 : stlcTm
scoped syntax:60 "Ref " stlcTy:61 : stlcTy
scoped syntax:60 "ref " stlcTm:61 : stlcTm
scoped syntax:60 "loc " stlcTm:61 : stlcTm
scoped syntax:60 "!" stlcTm:61 : stlcTm
scoped syntax:55 stlcTm:56 " ; " stlcTm:55 : stlcTm

scoped syntax stlcCtx " / " term:max " ⊢ " stlcTm " ⦂ " stlcTy : stlcQuoted

abbrev Tm.tseq t₁ t₂ :=
  Tm.app (.abs "X" .unit t₂) t₁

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
  subst := `STLCRef.subst
  hasType := `STLCRef.HasType

def extendedTyHandler : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| Nat) =>
        return mkConst ``Ty.nat
    | `(stlcTy| Unit) =>
        return mkConst ``Ty.unit
    | `(stlcTy| Ref $τ:stlcTy) => do
        let τ ← recur τ
        return mkApp (mkConst ``Ty.ref) τ
    | _ => k T

def tyHandlers : TyElabHandler :=
  extendedTyHandler.orElse (commonTyHandler language)

partial def elabTy : TyElab :=
  tyHandlers elabTy <| unsupportedTy language

def extendedTmHandler : TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    | `(stlcTm| $n:num) => do
        return (mkApp (mkConst ``Tm.const) (mkNatLit n.getNat), free )

    | `(stlcTm| Nat) => do
        throwError "`Nat` is not a valid term."

    | `(stlcTm| succ $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.succ) t, free)

    | `(stlcTm| pred $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.pred) t, free)

    | `(stlcTm| $t₁:stlcTm * $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.mult) t₁ t₂, free)

    | `(stlcTm| if0 $c:stlcTm then $t:stlcTm else $e:stlcTm) => do
        let (c, free) ← recur Γ free c
        let (t, free) ← recur Γ free t
        let (e, free) ← recur Γ free e
        return (mkApp3 (mkConst ``Tm.ite0) c t e, free)

    | `(stlcTm| Unit) => do
        throwError "`Unit` is not a valid term."

    | `(stlcTm| unit) => do
        return (mkConst ``Tm.unit, free)

    | `(stlcTm| ref $t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.ref) t, free)

    | `(stlcTm| !$t:stlcTm) => do
        let (t, free) ← recur Γ free t
        return (mkApp (mkConst ``Tm.deref) t, free)

    | `(stlcTm| loc $n:num) => do
        return (mkApp (mkConst ``Tm.loc) (mkNatLit n.getNat), free )

    | `(stlcTm| $t₁:stlcTm := $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.assign) t₁ t₂, free)

    | `(stlcTm| $t₁:stlcTm ; $t₂:stlcTm) => do
        let (t₁, free) ← recur Γ free t₁
        let (t₂, free) ← recur Γ free t₂
        return (mkApp2 (mkConst ``Tm.tseq) t₁ t₂, free)

    | _ => k Γ free t

def tmHandlers : TmElabHandler :=
  extendedTmHandler.orElse (commonTmHandler language elabTy)

partial def elabTm : TmElab :=
  tmHandlers elabTm unsupportedTm

def elabCtx : CtxElab := elabCtxCommon language elabTy

-- `HasType` takes the store typing as an extra first argument,
-- so we build typing judgments here instead of in `elabQuoted`.
-- `HasType`은 저장소 타이핑을 첫 번째 인자로 추가로 받는다. 따라서 타이핑 판단은 `elabQuoted` 대신
-- 여기서 구성한다.
def mkHasType (δ Γ t T : Expr) : TermElabM Expr := do
  let some hasType ← resolveId? (mkIdent language.hasType)
    | throwError "unknown declaration `{language.hasType}`"
  return mkApp4 hasType δ Γ t T

@[scoped term_elab StlcCommon.bracket]
def elabBracket : TermElab :=
  fun stx expectedType? => do
    match stx with
    | `(<{ $Γ:stlcCtx / $δ:term ⊢ $t:stlcTm ⦂ $T:stlcTy }>) => do
        let (Γ, scope) ← elabCtx Γ
        let (t, _) ← elabTm scope [] t
        let T ← elabTy T
        let δ ← elabTermEnsuringType δ (mkApp (mkConst ``List [levelZero]) (mkConst ``Ty))
        mkHasType δ Γ t T
    | `(<{ $_:stlcCtx ⊢ $_:stlcTm ⦂ $_:stlcTy }>) =>
        throwError "typing judgments need a store typing: write `Γ / δ ⊢ t ⦂ τ`"
    | `(<{ $q:stlcQuoted }>) =>
        elabQuoted language elabTy elabTm elabCtx q expectedType?
    | _ => throwUnsupportedSyntax

end Elab

open scoped Elab

namespace Delab

open StlcCommon Elab Delab
open Lean PrettyPrinter Delaborator

@[app_unexpander Ty.nat]
private def Ty.unexpandNat : Unexpander
  | stx => do
    let Nat := mkObjectIdentFrom stx "Nat"
    let T ← `(stlcTy| $Nat:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.unit]
private def Ty.unexpandUnit : Unexpander
  | stx => do
    let Unit := mkObjectIdentFrom stx "Unit"
    let T ← `(stlcTy| $Unit:ident)
    `(<{ $T:stlcTy }>)

@[app_unexpander Ty.arrow]
private def Ty.unexpandArrow : Unexpander := Delab.unexpandArrow

@[app_unexpander Ty.ref]
private def Ty.unexpandRef : Unexpander
  | `($_ $T) => do
      let T' := getTy T
      `(<{ Ref $T':stlcTy }>)
  | _ => throw ()

private def reservedNames : String → Bool
  | "Nat" | "Unit" | "succ" | "pred"
  | "if0" | "ref" | "loc" | "Ref"
  | "unit" => true
  | _ => false

@[app_unexpander Tm.var]
private def Tm.unexpandVar : Unexpander := Delab.unexpandVar reservedNames ``Tm.var

@[app_delab Tm.var]
private def Tm.delabVar : Delab := Delab.delabVar ``Tm.var

@[app_unexpander Tm.app]
private def Tm.unexpandApp : Unexpander := Delab.unexpandApp

@[app_unexpander Tm.abs]
private def Tm.unexpandAbs : Unexpander := Delab.unexpandAbs

@[app_unexpander Tm.const]
private def Tm.unexpandConst : Unexpander
  | `($_ $n:num) => `(<{ $n:num }>)
  | _ => throw ()

@[app_unexpander Tm.succ]
private def Tm.unexpandSucc : Unexpander
  | stx@`($_ $t) => do
      let succ := mkObjectIdentFrom stx "succ"
      let t' := getTm t
      `(<{ $succ:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.pred]
private def Tm.unexpandPred : Unexpander
  | stx@`($_ $t) => do
      let pred := mkObjectIdentFrom stx "pred"
      let t' := getTm t
      `(<{ $pred:ident $t':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.mult]
private def Tm.unexpandMult : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm * $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.tseq]
private def Tm.unexpandTseq : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm ; $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.ite0]
private def Tm.unexpandIte0 : Unexpander
  | `($_ $c $t $e) => do
      let c' := getTm c
      let t' := getTm t
      let e' := getTm e
      `(<{ if0 $c':stlcTm then $t':stlcTm else $e':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.unit]
private def Tm.unexpandUnit : Unexpander
  | stx => do
      let unit := mkObjectIdentFrom stx "unit"
      let t ← `(stlcTm| $unit:ident)
      `(<{ $t:stlcTm }>)

@[app_unexpander Tm.assign]
private def Tm.unexpandAssign : Unexpander
  | `($_ $t₁ $t₂) => do
      let t₁' := getTm t₁
      let t₂' := getTm t₂
      `(<{ $t₁':stlcTm := $t₂':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.ref]
private def Tm.unexpandRef : Unexpander
  | `($_ $t₁) => do
      let t₁' := getTm t₁
      `(<{ ref $t₁':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.deref]
private def Tm.unexpandDeref : Unexpander
  | `($_ $t₁) => do
      let t₁' := getTm t₁
      `(<{ !$t₁':stlcTm }>)
  | _ => throw ()

@[app_unexpander Tm.loc]
private def Tm.unexpandLoc : Unexpander
  | `($_ $n:num) => `(<{ loc $n:num }>)
  | _ => throw ()

end Delab
--  END DETAILS
-- 세부 설명 끝

--  Intuitively:
-- 각 항의 의미는 다음과 같다.
--  - `ref t` (formally, `ref t`) allocates a new reference cell with the
--    value `τ` and reduces to the location of the newly allocated cell;
-- - `ref t`(형식 표기로는 `ref t`)는 값 `τ`를 담은 새 참조 셀을 할당하고 그 셀의 위치로 축약된다.
--  - `!t` (formally, `deref t`) reduces to the contents of the cell
--    referenced by `τ`;
-- - `!t`(형식 표기로는 `deref t`)는 `τ`가 가리키는 셀의 내용으로 축약된다.
--  - `t₁ := t₂` (formally, `assign t₁ t₂`) assigns `t₂` to the cell
--    referenced by `t₁`; and
-- - `t₁ := t₂`(형식 표기로는 `assign t₁ t₂`)는 `t₁`이 가리키는 셀에 `t₂`를 대입한다.
--  - `l` (formally, `loc l`) is a reference to the cell at location `l`.
--    We'll discuss locations later.
-- - `l`(형식 표기로는 `loc l`)은 위치 `l`에 있는 셀에 대한 참조다. 위치는 뒤에서 다시 다룬다.
--
--  In informal examples, we'll also freely use the extensions of the STLC
--  developed in the MoreStlc chapter; however, to keep the proofs small,
--  we won't bother formalizing them again here. (It would be easy to do
--  so, since there are no very interesting interactions between those
--  features and references.)
-- 비형식적인 예에서는 MoreStlc 장에서 살펴본 STLC의 확장 기능도 자유롭게 사용한다. 증명을 짧게
-- 유지하기 위해 여기서 그 기능을 다시 형식화하지는 않는다. (참조와 특별히 복잡하게 상호작용하는
-- 기능은 없으므로 다시 형식화하기는 쉽다.)

--  ### Typing (Preview)
-- ### 타이핑 미리 보기

--  Informally, the typing rules for allocation, dereferencing, and
--  assignment look roughly like this:
-- 할당, 역참조, 대입의 타이핑 규칙을 비형식적으로 쓰면 대략 다음과 같다.
--
--            Γ ⊢ t₁ ⦂ τ₁
--      ---------------------  (ref)
--        Γ ⊢ ref t₁ ⦂ Ref τ₁
--
--            Γ ⊢ t₁ ⦂ Ref τ₁
--      ---------------------  (deref)
--           Γ ⊢ !t₁ ⦂ τ₁
--
--            Γ ⊢ t₁ ⦂ Ref τ₂
--            Γ ⊢ t₂ ⦂ τ₂
--      ---------------------  (assign)
--      Γ ⊢ t₁ := t₂ ⦂ Unit
--
--  The rule for locations will require a bit more machinery, and this will
--  motivate some changes to the other rules; we'll come back to this
--  later.
-- 위치에 대한 규칙을 세우려면 몇 가지 개념을 더 도입해야 하고, 그에 맞춰 다른 규칙도 수정해야
-- 한다. 이 문제는 뒤에서 다시 살펴본다.

--  ### Values and Substitution
-- ### 값과 치환

--  Besides abstractions, numbers, and the unit value, we have one new type
--  of value: locations.
-- 추상화, 수, 유닛 값에 더해 위치라는 새 종류의 값이 생긴다.
--
--  A location is a concrete pointer value — think of it like an address in
--  memory. Locations should never be written directly by programmers; they
--  are used to keep track of the intermediate states of programs involving
--  references. In particular, the result of a `ref` expression is a
--  location.
-- 위치는 메모리 주소처럼 구체적인 포인터 값이다. 프로그래머가 프로그램에 위치를 직접 쓰는 일은
-- 없다. 위치는 참조를 사용하는 프로그램이 거치는 중간 상태를 나타내는 데 쓰인다. 특히 `ref` 식의
-- 결과가 위치다.

inductive Tm.IsValue : Tm → Prop :=
  | abs : forall x τ₂ t₁,
      IsValue <{λx : τ₂. t₁}>
  | nat : forall (n : Nat),
      IsValue (.const n)
  | unit :
      IsValue <{ unit }>
  | loc_ : forall (l : Nat),
      IsValue (.loc l)

attribute [StlcRefEval] Tm.IsValue.abs Tm.IsValue.nat Tm.IsValue.unit Tm.IsValue.loc_

--  We write `loc_` rather than `loc` because `loc` is a keyword introduced
--  by the `<{ ... }>` notation for references; the trailing underscore
--  avoids a clash when naming this case in `induction`/ `cases`. The same
--  applies to `ref_` below.
-- `loc`는 참조 표기법 `<{ ... }>`에서 도입하는 키워드라서 여기서는 `loc_`로 쓴다. 끝에 밑줄을
-- 붙이면 `induction`이나 `cases`에서 이 경우의 이름을 쓸 때 충돌을 피할 수 있다. 아래의 `ref_`도
-- 마찬가지다.
--
--  Extending substitution to handle the new syntax of terms is
--  straightforward: substituting into a pointer leaves it unchanged.
-- 새 항 구문에 맞춰 치환을 확장하기는 쉽다. 포인터를 치환하면 원래 포인터가 그대로 남는다.

def subst (x : String) (s : Tm) (t : Tm) : Tm :=
  match t with
  -- pure STLC
-- 순수 STLC
  | .var y =>
      if x = y then s else t
  | .abs y τ t₁ =>
      if x = y then t else <{ λ y : τ . [x := s] t₁ }>
  | .app t₁ t₂ =>
      <{ ([x := s] t₁) ([x := s] t₂) }>
  -- numbers
-- 수
  | .const _ =>
      t
  | .succ t₁ =>
      <{ succ ([x := s] t₁) }>
  | .pred t₁ =>
      <{ pred ([x := s] t₁) }>
  | .mult t₁ t₂ =>
      <{ ([x := s] t₁) * ([x := s] t₂) }>
  | .ite0 t₁ t₂ t₃ =>
      <{
        if0 [x := s] t₁
        then [x := s] t₂
        else [x := s] t₃
      }>
  -- unit
-- 단위 타입
  | .unit => <{ unit }>
  -- references
-- 참조
  | .ref t₁ =>  <{ ref ([x := s] t₁) }>
  | .deref t₁ =>  <{ !([x := s] t₁) }>
  | .loc n => .loc n
  | .assign t₁ t₂ =>
      <{ ([x := s] t₁) := ([x := s] t₂) }>

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter in
@[app_unexpander subst]
def unexpandSubst : Unexpander := StlcCommon.Delab.unexpandSubst
--  END DETAILS
-- 세부 설명 끝

--  ## Pragmatics
-- ## 참조의 활용

--  ### Side Effects and Sequencing
-- ### 부수 효과와 순차 실행

--  The fact that we've chosen the result of an assignment expression to be
--  the trivial value `unit` allows a nice abbreviation for *sequencing*.
--  For example, we can write
-- 대입식의 결과를 유일한 유닛 값 `unit`으로 정한 덕분에 *순차 실행*을 간결하게 표기할 수 있다.
-- 예를 들어 다음 식은

--  R:=succ(!R); !R

--  as an abbreviation for
-- 아래 식을 줄여 쓴 것이다.

--  (λX:Unit. !R) (R:=succ(!R))

--  This has the effect of reducing two expressions in order and returning
--  the value of the second. Restricting the type of the first expression
--  to `Unit` helps the typechecker to catch some silly errors by
--  permitting us to throw away the first value only if it is really
--  guaranteed to be trivial.
-- 두 식을 순서대로 축약한 뒤 두 번째 식의 값을 돌려준다. 첫 번째 식의 타입을 `Unit`으로 제한하면
-- 그 결과가 반드시 자명한 값일 때만 버릴 수 있어서 타입 검사기가 부주의한 실수를 일부 잡아낸다.
--
--  Notice that, if the second expression is also an assignment, then the
--  type of the whole sequence will be `Unit`, so we can validly place it
--  to the left of another `;` to build longer sequences of assignments:
-- 두 번째 식도 대입이라면 전체 식의 타입도 `Unit`이다. 따라서 이 식을 다시 `;` 왼쪽에 놓아 대입을
-- 더 길게 이어 쓸 수 있다.

--  R:=succ(!R); R:=succ(!R); R:=succ(!R); R:=succ(!R); !R

--  Formally, we introduce sequencing as a *derived form* `tseq` that
--  expands into an abstraction and an application.
-- 형식적으로는 순차 실행을 추상화와 적용으로 전개되는 *파생 구문* `tseq`로 도입한다.

sf_recall
  abbrev Tm.tseq (t₁ t₂ : Tm) : Tm :=
    Tm.app (.abs "X" .unit t₂) t₁

--  We also give it its own sequencing notation, using semi-colon.
-- 세미콜론을 사용하는 순차 실행 전용 표기법도 정의한다.

/-- info: <{ R := succ (!R) ; !R }> : Tm -/
#guard_msgs in
#check Tm.tseq <{R := succ (!R)}> <{!R}>

--  ### References and Aliasing
-- ### 참조와 별칭

--  It is important to bear in mind the difference between the *reference*
--  that is bound to some variable `r` and the *cell* in the store that is
--  pointed to by this reference.
-- 변수 `r`에 묶인 *참조*와 그 참조가 가리키는 저장소의 *셀*은 구분해야 한다.
--
--  If we make a copy of `r`, for example by binding its value to another
--  variable `s`, what gets copied is only the reference, not the contents
--  of the cell itself.
-- 예를 들어 `r`의 값을 다른 변수 `s`에 묶어 복사하면 참조만 복사되고 셀의 내용은 복사되지 않는다.
--
--  For example, after reducing
-- 예를 들어 다음 식을 축약하고 나면
--
--      let R = ref 4 in
--      let S = R in
--      S := 82;
--      (!R)+1
--
--  the cell referenced by `R` will contain the value `82`, while the
--  result of the whole expression will be `83`. The references `R` and `S`
--  are said to be *aliases* for the same cell.
-- `R`이 가리키는 셀에는 값 `82`가 들어 있고 식 전체의 결과는 `83`이다. 이때 참조 `R`과 `S`를 같은
-- 셀의 *별칭*이라고 한다.
--
--  The possibility of aliasing can make programs with references quite
--  tricky to reason about. For example, the expression
-- 별칭이 생길 수 있어서 참조를 사용하는 프로그램의 동작을 추론하기가 꽤 까다롭다. 예를 들어 다음
-- 식은
--
--      R := 4; R := !S
--
--  assigns `4` to `R` and then immediately overwrites it with `S`'s
--  current value; this has exactly the same effect as the single
--  assignment
-- `R`에 `4`를 대입한 직후 그 자리에 `S`의 현재 값을 덮어쓴다. 따라서 다음 한 번의 대입과 효과가
-- 정확히 같다.
--
--      R := !S
--
--  *unless* we happen to do it in a context where `R` and `S` are aliases
--  for the same cell!
-- 단, `R`과 `S`가 같은 셀의 별칭인 상황에서 실행하면 이야기가 *달라진다*!
--
--      let R = ref 0 in
--      let S = R in
--      R := 4; R := !S

--  ### Shared State
-- ### 공유 상태

--  Of course, aliasing is also a large part of what makes references
--  useful. In particular, it allows us to set up "implicit communication
--  channels" — shared state — between different parts of a program. For
--  example, suppose we define a reference cell and two functions that
--  manipulate its contents:
-- 물론 참조가 유용한 이유 중 하나도 별칭이다. 특히 프로그램의 여러 부분이 공유 상태를 통해
-- 암묵적으로 통신할 수 있다. 예를 들어 참조 셀 하나와 그 내용을 바꾸는 함수 두 개를 다음처럼
-- 정의한다고 하자.
--
--      let C = ref 0 in
--      let Incc = λ_:Unit. (C := succ (!C); !C) in
--      let Decc = λ_:Unit. (C := pred (!C); !C) in
--        ...
--
--  Note that, since their argument types are `Unit`, the arguments to the
--  abstractions in the definitions of `Incc` and `Decc` are not providing
--  any useful information to the bodies of these functions (using the
--  wildcard `_` as the name of the bound variable is a reminder of this).
--  Instead, the purpose of these abstractions is to "slow down" the
--  execution of the function bodies. Since function abstractions are
--  values, the two `let`s are executed simply by binding these functions
--  to the names `Incc` and `Decc`, rather than by actually incrementing or
--  decrementing `C`. Later, each call to one of these functions results in
--  its body being executed once and performing the appropriate mutation on
--  `C`. Such functions are often called *thunks*.
-- `Incc`와 `Decc`의 정의에서 추상화의 인자 타입은 `Unit`이므로 인자는 함수 본문에 유용한 정보를
-- 주지 않는다. 바인딩되는 변수 이름에 와일드카드 `_`를 쓴 것도 이 때문이다. 여기서 추상화의 목적은
-- 본문 실행을 ‘미루는’ 데 있다. 함수 추상화는 값이므로 두 `let`은 실제로 `C`를 증가시키거나
-- 감소시키지 않고 함수를 `Incc`와 `Decc`라는 이름에 묶는다. 이후 두 함수 중 하나를 호출할 때마다
-- 그 본문을 한 번 실행해 `C`를 바꾼다. 이런 함수를 흔히 *성크(thunk)*라고 한다.
--
--  In the context of these declarations, calling `Incc` results in changes
--  to `C` that can be observed by calling `Decc`. For example, if we
--  replace the `...` with `(Incc unit; Incc unit; Decc
--  unit)`, the result
--  of the whole program will be `1`.
-- 이 선언들이 있는 곳에서는 `Incc`를 호출해서 `C`를 변경한 결과를 `Decc` 호출로 관찰할 수 있다.
-- 예를 들어 `...` 자리에 `(Incc unit; Incc unit; Decc unit)`를 넣으면 프로그램 전체의 결과는 `1`이다.

--  ### Objects
-- ### 객체

--  We can go a step further and write a *function* that creates `C`,
--  `Incc`, and `Decc`, packages `Incc` and `Decc` together into a record,
--  and returns this record:
-- 한 걸음 더 나아가 `C`, `Incc`, `Decc`를 만들고 `Incc`와 `Decc`를 레코드로 묶어 돌려주는 *함수*를
-- 작성할 수 있다.

--  Newcounter =
--    λ_:Unit.
--        let C = ref 0 in
--        let Incc = λ_:Unit. (C := succ (!C); !C) in
--        let Decc = λ_:Unit. (C := pred (!C); !C) in
--        {i=Incc, d=Decc}

--  Now, each time we call `Newcounter`, we get a new record of functions
--  that share access to the same storage cell `C`. The caller of
--  `Newcounter` can't get at this storage cell directly, but can affect it
--  indirectly by calling the two functions. In other words, we've created
--  a simple form of *object*.
-- 이제 `Newcounter`를 호출할 때마다 같은 저장 셀 `C`를 공유하는 함수들이 담긴 새 레코드를 얻는다.
-- `Newcounter`의 호출자는 셀에 직접 접근할 수는 없지만 두 함수를 호출해 간접적으로 내용을 바꿀 수
-- 있다. 이렇게 간단한 형태의 *객체*를 만들었다.

--  let C₁ = newcounter unit in
--  let C₂ = newcounter unit in
--  // we've allocated two separate storage cells now!
--  let R₁ = C₁.i unit in
--  let R₂ = C₂.i unit in
--  R₂  // yields 1, not 2!

--  ### Exercise (1 star): store_draw (Manually graded) ⭐
-- ### 연습문제(별 1개): store_draw (수동 채점) ⭐

--  Draw (on paper) the contents of the store at the point in execution
--  where the first two `let`s have finished and the third one is about to
--  begin.
-- 첫 두 `let`의 실행이 끝나고 세 번째를 시작하기 직전의 저장소 내용을 종이에 그려 보라.

--  ### References to Compound Types
-- ### 복합 타입에 대한 참조

--  A reference cell need not contain just a number: the primitives we've
--  defined above allow us to create references to values of any type,
--  including functions. For example, we can use references to functions to
--  give a(n inefficient) implementation of arrays of numbers as follows.
-- 참조 셀에는 수 외에도 여러 값을 담을 수 있다. 앞서 정의한 기본 연산으로 함수를 포함한 모든
-- 타입의 값에 대한 참조를 만들 수 있다. 예를 들어 함수에 대한 참조로 수의 배열을 다음처럼 구현할
-- 수 있다. 다만 효율적이지는 않다.
--
--  Write `NatArray` for the type `Ref (Nat→Nat)`.
-- `Ref (Nat→Nat)` 타입을 `NatArray`라고 쓰자.
--
--  Recall the `Equal` function from the MoreStlc chapter:
-- MoreStlc 장의 `Equal` 함수를 떠올려 보자.
--
--      Equal =
--        fix
--          (λEq:Nat→Nat→Bool.
--              λM:Nat. λN:Nat.
--                if M=0 then iszero n
--                else if N=0 then false
--                else Eq (pred m) (pred n))
--
--  To build a new array, we allocate a reference cell and fill it with a
--  function that, when given an index, always returns `0`.
-- 새 배열을 만들 때는 참조 셀을 할당하고, 어떤 인덱스를 주어도 항상 `0`을 돌려주는 함수를 그 셀에
-- 넣는다.
--
--      Newarray = λ_:Unit. ref (λN:Nat.0)
--
--  To look up an element of an array, we apply the function to the desired
--  index.
-- 배열의 원소를 읽을 때는 원하는 인덱스에 그 함수를 적용한다.
--
--      Lookup = λA:NatArray. λN:Nat. (!A) N
--
--  The interesting part of the encoding is the `Update` function. It takes
--  an array, an index, and a new value to be stored at that index, and it
--  does its job by creating (and storing in the reference) a new function
--  that, when it is asked for the value at this very index, returns the
--  new value that was given to `Update`, while on all other indices it
--  passes the lookup to the function that was previously stored in the
--  reference.
-- 이 표현에서 흥미로운 부분은 `Update` 함수다. 배열과 인덱스, 그 인덱스에 저장할 새 값을 받아 새
-- 함수를 만든 뒤 참조 셀에 저장한다. 새 함수는 바로 그 인덱스의 값을 요청받으면 `Update`에 전달된
-- 새 값을 돌려주고, 다른 모든 인덱스에서는 참조 셀에 전에 들어 있던 함수에 조회를 맡긴다.

--  Update = λA:NatArray. λM:Nat. λV:Nat.
--    let Oldf = !A in
--    A := (λN:Nat. if Equal M N then V else Oldf N);

--  References to values containing other references can also be very
--  useful, allowing us to define data structures such as mutable lists and
--  trees.
-- 다른 참조를 포함한 값에 대한 참조도 유용하다. 이를 이용하면 가변 리스트나 가변 트리 같은 자료
-- 구조를 정의할 수 있다.

--  ### Exercise (2 stars): compact_update (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): compact_update (수동 채점) ⭐⭐

--  If we defined `Update` more compactly like this
-- `Update`를 다음처럼 더 간결하게 정의한다면
--
--      Update = λA:NatArray. λM:Nat. λV:Nat.
--          A := (λN:Nat. if Equal M N then V else (!A) N);
--
--  would it behave the same?
-- 동작도 같을까?

--  ### Null References
-- ### 널 참조

--  There is one final significant difference between our references and
--  C-style mutable variables: in C-like languages, variables holding
--  pointers into the heap may sometimes have the value `NULL`.
--  Dereferencing such a "null pointer" is an error, and results either in
--  a clean exception (Java and C#) or in arbitrary and possibly insecure
--  behavior (C and relatives like C++). Null pointers cause significant
--  trouble in C-like languages: the fact that any pointer might be null
--  means that any dereference operation in the program can potentially
--  fail.
-- 여기서 정의한 참조와 C 방식의 가변 변수 사이에는 중요한 차이가 하나 더 있다. C 계열 언어에서는
-- 힙을 가리키는 포인터 변수의 값이 `NULL`일 수 있다. 이런 ‘널 포인터’를 역참조하면 오류가 난다.
-- Java나 C#에서는 예외가 발생하고, C나 C++ 같은 언어에서는 동작을 예측할 수 없어 보안 문제로
-- 이어질 수도 있다. 널 포인터는 C 계열 언어에서 골칫거리다. 어떤 포인터든 널일 수 있으므로
-- 프로그램 어디서든 역참조에 실패할 수 있다.
--
--  Even in ML-like languages, there are sometimes situations where we may
--  or may not have a valid pointer in our hands. Fortunately, there is no
--  need to extend the basic mechanisms of references to represent such
--  situations: the sum types introduced in the MoreStlc chapter already
--  give us what we need.
-- ML 계열 언어에서도 유효한 포인터가 있을 수도, 없을 수도 있는 상황이 생긴다. 다행히 이를 표현하기
-- 위해 참조의 기본 기능을 확장할 필요는 없다. MoreStlc 장에서 도입한 합 타입이면 충분하다.
--
--  First, we can use sums to build an analog of the `option` types
--  introduced in the Lists chapter of *Logical Foundations*. Define
--  `Option τ` to be an abbreviation for `Unit + τ`.
-- 먼저 합 타입으로 *Logical Foundations*의 Lists 장에서 도입한 `option` 타입에 해당하는 것을 만들
-- 수 있다. `Option τ`를 `Unit + τ`의 약칭으로 정의하자.
--
--  Then a "nullable reference to a `τ`" is simply an element of the type
--  `Option (Ref τ)`.
-- 그러면 ‘널일 수 있는 `τ`에 대한 참조’는 단순히 `Option (Ref τ)` 타입의 원소다.

--  ### Garbage Collection
-- ### 가비지 컬렉션

--  A last issue that we should mention before we move on with formalizing
--  references is storage *de*-allocation. We have not provided any
--  primitives for freeing reference cells when they are no longer needed.
--  Instead, like many modern languages (including OCaml, Haskell, Java,
--  etc.), we rely on the run-time system to perform *garbage collection*,
--  automatically identifying and reusing cells that can no longer be
--  reached by the program.
-- 참조를 형식화하기 전에 짚어 둘 마지막 주제는 저장 공간의 *할당 해제*다. 여기서는 불필요해진 참조
-- 셀을 해제하는 기본 연산을 제공하지 않았다. OCaml, Haskell, Java 등 현대 언어 다수와 마찬가지로
-- 런타임 시스템의 *가비지 컬렉션*에 의존한다. 프로그램이 더 이상 접근할 수 없는 셀을 런타임이
-- 자동으로 찾아 재사용한다.
--
--  This is *not* just a question of taste in language design: it is
--  extremely difficult to achieve type safety in the presence of an
--  explicit deallocation operation; only the Rust language has made this
--  practical, at the cost of significantly constraining the creation and
--  use of aliases.
-- 이는 언어 설계자의 취향만으로 정할 문제가 *아니다*. 명시적인 할당 해제 연산을 제공하면서 타입
-- 안전성을 보장하기는 매우 어렵다. Rust는 별칭의 생성과 사용을 크게 제한하는 대가로 이를 실용화한
-- 유일한 언어다.
--
--  One reason for this difficulty is the familiar *dangling reference*
--  problem: we allocate a cell holding a number, save a reference to it in
--  some data structure, use it for a while, then deallocate it and
--  allocate a new cell holding a boolean, possibly reusing the same
--  storage. Now we can have two names for the same storage cell — one with
--  type `Ref Nat` and the other with type `Ref Bool`.
-- 그 이유 하나는 잘 알려진 *댕글링 참조* 문제다. 수를 담는 셀을 할당하고 그 참조를 자료 구조에
-- 보관한 뒤 한동안 사용하다가 해제했다고 하자. 이후 불리언 값을 담는 새 셀을 할당하면 같은 저장
-- 공간을 재사용할 수 있다. 그러면 같은 셀을 가리키는 두 이름 중 하나의 타입은 `Ref Nat`이고 다른
-- 하나의 타입은 `Ref Bool`이 된다.

--  ### Exercise (2 stars): type_safety_violation (Manually graded) ⭐⭐
-- ### 연습문제(별 2개): type_safety_violation (수동 채점) ⭐⭐

--  Show how this can lead to a violation of type safety.
-- 이 상황이 어떻게 타입 안전성을 깨뜨릴 수 있는지 보여라.

--  ## Operational Semantics
-- ## 연산 의미론

--  ### Locations
-- ### 위치

--  The most subtle aspect of the treatment of references appears when we
--  consider how to formalize their operational behavior. One way to see
--  why is to ask, "What should be the *values* of type `Ref τ`?" The
--  crucial observation that we need to take into account is that reducing
--  a `ref` operator should *do* something — namely, allocate some storage
--  — and the result of the operation should be a reference to this
--  storage.
-- 참조를 다룰 때 가장 미묘한 문제는 그 동작을 어떻게 형식화할지에서 드러난다. ‘`Ref τ` 타입의
-- *값*은 무엇이어야 할까?’라고 물어보면 이유를 알 수 있다. `ref` 연산자를 축약하는 일은 실제로
-- 무언가를 *해야* 한다. 저장 공간을 할당하고, 연산의 결과로 그 공간에 대한 참조를 내놓아야 한다.
--
--  What, then, is a reference?
-- 그렇다면 참조란 무엇일까?
--
--  The run-time store in most programming-language implementations is
--  essentially just a big array of bytes. The run-time system keeps track
--  of which parts of this array are currently in use. When we need to
--  allocate a new reference cell, we allocate a large enough segment from
--  the free region of the store (4 bytes for integer cells, 8 bytes for
--  cells storing `Float`s, etc.), record somewhere that it is being used,
--  and return the index (typically, a 32- or 64-bit integer) of the start
--  of the newly allocated region. These indices are references.
-- 대부분의 프로그래밍 언어 구현에서 런타임 저장소는 사실상 커다란 바이트 배열이다. 런타임은 배열의
-- 어느 부분을 사용 중인지 추적한다. 새 참조 셀이 필요하면 저장소의 빈 영역에서 충분히 큰 구간을
-- 할당하고(정수 셀은 4바이트, `Float` 셀은 8바이트 등) 그 구간이 사용 중임을 기록한다. 그런 다음
-- 새 구간이 시작되는 인덱스(보통 32비트 또는 64비트 정수)를 돌려준다. 이 인덱스가 바로 참조다.
--
--  For present purposes, there is no need to be quite so concrete. We can
--  think of the store as an array of *values*, rather than an array of
--  bytes, abstracting away from the different sizes of the run-time
--  representations of different values. A reference, then, is simply an
--  index into the store. (If we like, we can even abstract away from the
--  fact that these indices are numbers, but for purposes of formalization
--  in Lean it is convenient to use numbers.) We use the word *location*
--  instead of *reference* or *pointer* to emphasize this abstract quality.
-- 여기서는 그렇게 세부적으로 모델링할 필요가 없다. 저장소를 *값*의 배열로 생각하면 런타임에서
-- 값마다 표현 크기가 다르다는 점을 생략할 수 있다. 그러면 참조는 단순한 저장소 인덱스다. (인덱스가
-- 수라는 사실까지 추상화해도 되지만 Lean으로 형식화할 때는 수를 쓰는 편이 편리하다.) 이처럼
-- 추상적이라는 점을 강조하기 위해 *참조*나 *포인터* 대신 *위치*라는 말을 쓴다.
--
--  Treating locations abstractly in this way will prevent us from modeling
--  the *pointer arithmetic* found in low-level languages such as C. This
--  limitation is intentional. While pointer arithmetic is occasionally
--  very useful, especially for implementing low-level services such as
--  garbage collectors, it cannot be tracked by most type systems: knowing
--  that location `n` in the store contains a `Float` doesn't tell us
--  anything useful about the type of location `n+4`. In C, pointer
--  arithmetic is a notorious source of type-safety violations.
-- 위치를 이렇게 추상적으로 다루면 C 같은 저수준 언어의 *포인터 산술*은 모델링할 수 없다. 이는
-- 의도적인 제약이다. 포인터 산술은 가비지 컬렉터 같은 저수준 서비스를 구현할 때 유용하지만
-- 대부분의 타입 시스템은 그 결과를 추적할 수 없다. 저장소의 위치 `n`에 `Float`가 있다는 사실로는
-- 위치 `n+4`의 타입을 짐작할 수 없다. C에서 포인터 산술은 타입 안전성을 깨뜨리기로 악명이 높다.

--  ### Stores
-- ### 저장소

--  Recall that, in the small-step operational semantics for Imp, the step
--  relation needed to carry along an auxiliary state in addition to the
--  program being executed. In the same way, once we have added reference
--  cells to the STLC, our step relation must carry along a store to keep
--  track of the contents of reference cells.
-- Imp의 작은 단계 연산 의미론에서 단계 관계는 실행 중인 프로그램과 함께 보조 상태를 전달했다.
-- 마찬가지로 STLC에 참조 셀을 추가하면 셀의 내용을 추적하기 위해 단계 관계가 저장소도 전달해야
-- 한다.
--
--  We could re-use the same functional representation we used for states
--  in Imp, but for carrying out the proofs in this chapter it is actually
--  more convenient to represent a store simply as a *list* of values. (The
--  reason we didn't use this representation before is that, in Imp, a
--  program could modify any location at any time, so states had to be
--  ready to map *any* variable to a value. However, in the STLC with
--  references, the only way to create a reference cell is with `ref t₁`,
--  which puts the value of `t₁` in a new reference cell and reduces to the
--  location of the newly created reference cell. When reducing such an
--  expression, we can just add a new reference cell to the end of the list
--  representing the store.)
-- Imp의 상태처럼 함수로 표현해도 되지만, 이 장의 증명에서는 저장소를 값의 *리스트*로 나타내는 편이
-- 편리하다. (Imp에서는 프로그램이 언제든 어느 위치나 바꿀 수 있으므로 상태가 *어떤* 변수에도 값을
-- 대응시킬 수 있어야 했다. 반면 참조를 갖춘 STLC에서는 `ref t₁`만이 새 참조 셀을 만든다. 이 식은
-- `t₁`의 값을 새 셀에 넣고 그 위치로 축약된다. 따라서 축약할 때 저장소를 나타내는 리스트 끝에 새
-- 셀을 붙이면 된다.)

abbrev Store := List Tm

--  We use `ρ[n]` to retrieve the value of the reference cell at location
--  `n` in the store `ρ`. Note that we must give a default value to `nth`
--  in case we try looking up an index which is too large. (In fact, we
--  never actually do this, but *proving* that we don't will require a bit
--  of work.)
-- 저장소 `ρ`의 위치 `n`에 있는 참조 셀의 값은 `ρ[n]`으로 읽는다. 너무 큰 인덱스를 조회할 경우를
-- 위해 `nth`에는 기본값을 줘야 한다. (실제로 그런 조회가 일어나지는 않지만, 이를 *증명*하려면 조금
-- 수고해야 한다.)

open scoped MyGetElem
instance : MyGetElem Store Nat Tm where
  getElem ρ n := ρ.getD n <{unit}>

@[simp]
theorem Store_get_succ_tl (hd : Tm) (tl : Store) (n : Nat) :
  (hd :: tl)[n + 1] = tl[n] := by rfl

@[simp]
theorem Store_get_zero_hd (hd : Tm) (tl : Store) :
  (hd :: tl)[0] = hd := by rfl

--  To update the store, we use the `List.set` function, which replaces the
--  contents of a cell at a particular index.
-- 저장소를 갱신할 때는 특정 인덱스의 셀 내용을 교체하는 `List.set` 함수를 사용한다.
--
--      def List.set : (l : List α) → (n : Nat) → (a : α) → List α
--        | cons _ as, 0,          b => cons b as
--        | cons a as, Nat.succ n, b => cons a (set as n b)
--        | nil,       _,          _ => nil
--
--  As might be expected, we will also need some technical lemmas; they are
--  straightforward to prove.
-- 증명에 필요한 보조정리가 몇 가지 더 있다. 모두 쉽게 증명할 수 있다.

theorem Store_get_set_eq (ρ : Store) (l : Nat) (x : Tm)
  (h : l < ρ.length) :
  (ρ.set l x)[l] = x := by
  induction ρ generalizing l with
  | nil => simp_all
  | cons hd tl ih => cases l <;> simp_all

theorem Store_get_set_neq (l₁ l₂ : Nat) (t : Tm) (ρ : Store) :
  l₁ ≠ l₂ ->
  (ρ.set l₂ t)[l₁] = ρ[l₁] := by
  induction ρ generalizing l₁ l₂ with
  | nil => simp
  | cons hd tl ih => cases l₁ <;> cases l₂ <;> simp_all

--  ### Reduction
-- ### 축약

--  Next, we need to extend the operational semantics to take stores into
--  account. Since the result of reducing an expression will in general
--  depend on the contents of the store in which it is reduced, the
--  evaluation rules should take not just a term but also a store as
--  argument. Furthermore, since the reduction of a term can cause side
--  effects on the store, and these may affect the reduction of other terms
--  in the future, the reduction rules need to return a new store. Thus,
--  the shape of the single-step reduction relation needs to change from
--  `t ⟶ t'` to `t / ρ ⟶ t' / ρ'`, where `ρ` and `ρ'` are the starting and
--  ending states of the store.
-- 이제 저장소를 고려하도록 연산 의미론을 확장해야 한다. 일반적으로 식의 축약 결과는 그때의 저장소
-- 내용에 의존하므로 평가 규칙은 항과 저장소를 함께 인자로 받아야 한다. 또한 항의 축약이 저장소에
-- 부수 효과를 일으켜 다른 항의 이후 축약에 영향을 줄 수 있으므로 축약 규칙은 새 저장소도 돌려줘야
-- 한다. 따라서 한 단계 축약 관계를 `t ⟶ t'`에서 `t / ρ ⟶ t' / ρ'`로 바꾼다. 여기서 `ρ`와 `ρ'`는
-- 각각 축약 전후의 저장소다.
--
--  To carry through this change, we first need to augment all of our
--  existing reduction rules with stores:
-- 이를 위해 먼저 기존의 모든 축약 규칙에 저장소를 추가한다.
--
--                  v₂.IsValue
--      ---------------------------------- (appAbs)
--      (λx:τ₂.t₁) v₂ / ρ ⟶ [x:=v₂]t₁ / ρ
--
--                 t₁ / ρ ⟶ t₁' / ρ'
--      --------------------------------   (app₁)
--              t₁ t₂ / ρ ⟶ t₁' t₂ / ρ'
--
--                 v₁.IsValue
--                 t₂ / ρ ⟶ t₂' / ρ'
--      --------------------------------   (app₂)
--              v₁ t₂ / ρ ⟶ v₁ t₂' / ρ'
--
--  Note that the first rule here returns the store unchanged, since
--  function application, in itself, has no side effects. The other two
--  rules simply propagate side effects from premise to conclusion.
-- 첫 번째 규칙은 저장소를 그대로 돌려준다. 함수 적용 자체에는 부수 효과가 없기 때문이다. 나머지 두
-- 규칙은 전제에서 발생한 부수 효과를 결론에 전달한다.
--
--  Now, the result of reducing a `ref` expression will be a fresh
--  location; this is why we included locations in the syntax of terms and
--  in the set of values. It is crucial to note that making this extension
--  to the syntax of terms does not mean that we intend *programmers* to
--  write terms involving explicit, concrete locations: such terms will
--  arise only as intermediate results during reduction. This may seem odd,
--  but it follows naturally from our design decision to represent the
--  result of every reduction step by a modified *term*. If we had chosen a
--  more "machine-like" model, e.g., with an explicit stack to contain
--  values of bound identifiers, then the idea of adding locations to the
--  set of allowed values might seem more obvious.
-- 이제 `ref` 식을 축약하면 새 위치를 얻는다. 이것이 항의 구문과 값의 집합에 위치를 포함한 이유다.
-- 구문을 확장해도 *프로그래머*가 구체적인 위치를 직접 적지는 않는다. 그런 항은 축약 도중 중간
-- 결과로만 나타난다. 낯설게 보일 수 있지만 각 축약 단계의 결과를 수정된 *항*으로 표현하기로 한
-- 데서 자연스럽게 따라온다. 예를 들어 바인딩된 식별자의 값을 명시적인 스택에 저장하는 식으로
-- 기계에 더 가까운 모델을 택했다면, 허용하는 값의 집합에 위치를 추가하는 일이 더 당연해 보였을
-- 것이다.
--
--  In terms of this expanded syntax, we can state reduction rules for the
--  new constructs that manipulate locations and the store. First, to
--  reduce a dereferencing expression `!t₁`, we must first reduce `t₁`
--  until it becomes a value:
-- 확장한 구문을 쓰면 위치와 저장소를 조작하는 새 구문의 축약 규칙을 기술할 수 있다. 먼저 역참조 식
-- `!t₁`을 축약하려면 `t₁`을 값이 될 때까지 축약한다.
--
--       t₁ / ρ ⟶ t₁' / ρ'
--      -------------------- (deref)
--      !t₁ / ρ ⟶ !t₁' / ρ'
--
--  Once `t₁` has finished reducing, we should have an expression of the
--  form `!l`, where `l` is some location. (A term that attempts to
--  dereference any other sort of value, such as a function or `unit`, is
--  erroneous, as is a term that tries to dereference a location that is
--  larger than the size ρ.length of the currently allocated store; the
--  reduction rules simply get stuck in this case. The type-safety
--  properties established below assure us that well-typed terms will never
--  misbehave in this way.)
-- `t₁`의 축약이 끝나면 식은 어떤 위치 `l`에 대해 `!l` 꼴이어야 한다. (함수나 `unit` 같은 다른
-- 종류의 값을 역참조하는 항은 오류다. 현재 할당된 저장소의 크기 ρ.length를 넘어선 위치를
-- 역참조하는 항도 마찬가지다. 그런 경우에는 적용할 축약 규칙이 없어 막힌다. 아래에서 증명할 타입
-- 안전성 성질은 타입이 올바른 항에서 이런 오류가 발생하지 않음을 보장한다.)
--
--           l < ρ.length
--      ------------------------ (derefLoc)
--      !(loc l) / ρ ⟶ ρ[l] / ρ
--
--  Next, to reduce an assignment expression `t₁:=t₂`, we must first reduce
--  `t₁` until it becomes a value (a location), and then reduce `t₂` until
--  it becomes a value (of any sort):
-- 대입식 `t₁:=t₂`를 축약하려면 먼저 `t₁`을 값(위치)이 될 때까지 축약하고, 이어서 `t₂`를 값(어떤
-- 종류든 가능)이 될 때까지 축약한다.
--
--            t₁ / ρ ⟶ t₁' / ρ'
--      ------------------------------ (assign₁)
--      t₁ := t₂ / ρ ⟶ t₁' := t₂ / ρ'
--
--               v₁.IsValue
--            t₂ / ρ ⟶ t₂' / ρ'
--      ------------------------------ (assign₂)
--      v₁ := t₂ / ρ ⟶ v₁ := t₂' / ρ'
--
--  Once we have finished with `t₁` and `t₂`, we have an expression of the
--  form `l:=v`, which we execute by updating the store to make location
--  `l` contain `v`:
-- `t₁`과 `t₂`의 축약이 끝나면 식은 `l:=v` 꼴이다. 이를 실행하면 저장소의 위치 `l`에 `v`가
-- 들어가도록 갱신한다.
--
--                 v.IsValue
--               l < ρ.length
--      -------------------------------- (assign)
--      loc l := v / ρ ⟶ unit / [l:=v]ρ
--
--  The notation `[l:=v]ρ` means "the store that maps `l` to `v` and maps
--  all other locations to the same thing as `ρ`". Note that the term
--  resulting from this reduction step is just `unit`; the interesting
--  result is the updated store.
-- `[l:=v]ρ`는 위치 `l`을 `v`에 대응시키고 나머지 모든 위치는 `ρ`와 같은 값에 대응시키는 저장소다.
-- 이 단계에서 결과 항은 그저 `unit`이다. 눈여겨볼 결과는 갱신된 저장소다.
--
--  Finally, to reduce an expression of the form `ref t₁`, we first reduce
--  `t₁` until it becomes a value:
-- 끝으로 `ref t₁` 꼴의 식을 축약하려면 `t₁`을 값이 될 때까지 축약한다.
--
--          t₁ / ρ ⟶ t₁' / ρ'
--      -------------------------- (ref)
--      ref t₁ / ρ ⟶ ref t₁' / ρ'
--
--  Then, to reduce the `ref` itself, we choose a fresh location at the end
--  of the current store — i.e., location `ρ.length` — and yield a new
--  store that extends `ρ` with the new value `v`.
-- 그런 다음 `ref` 자체를 축약하기 위해 현재 저장소 끝의 새 위치, 즉 `ρ.length`를 택하고 `ρ`에 새
-- 값 `v`를 추가한 저장소를 돌려준다.
--
--                 v.IsValue
--      -------------------------------- (refValue)
--      ref v / ρ ⟶ loc ρ.length / ρ, v
--
--  The value resulting from this step is the newly allocated location
--  itself. (Formally, `ρ, v` means `ρ.concat v` — i.e., to add a new
--  reference cell to the store, we append it to the end.)
-- 이 단계의 결괏값은 새로 할당한 위치 자체다. (형식적으로 `ρ, v`는 `ρ.concat v`를 뜻한다. 즉
-- 저장소 끝에 새 참조 셀을 붙인다.)
--
--  Note that these reduction rules do not perform any kind of garbage
--  collection: we simply allow the store to keep growing without bound as
--  reduction proceeds. This does not affect the correctness of the results
--  of reduction (after all, the definition of "garbage" is precisely parts
--  of the store that are no longer reachable and so cannot play any
--  further role in reduction), but it means that a naive implementation of
--  our evaluator might run out of memory where a more sophisticated
--  evaluator would be able to continue by reusing locations whose contents
--  have become garbage.
-- 이 축약 규칙들은 가비지 컬렉션을 수행하지 않는다. 축약이 진행됨에 따라 저장소가 제한 없이
-- 자라도록 둔다. ‘쓰레기’는 더 이상 접근할 수 없어 이후 축약에 관여하지 않는 저장소 부분이므로
-- 축약 결과의 정확성에는 영향이 없다. 다만 평가기를 단순하게 구현하면, 더 정교한 평가기가 쓰레기가
-- 차지하던 위치를 재사용해 계속 실행할 수 있는 상황에서도 메모리가 고갈될 수 있다.
--
--  Here are the rules again, formally:
-- 규칙을 형식적으로 다시 쓰면 다음과 같다.

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation)
-- 다음 표기법의 세부 구현은 건너뛰어도 된다.
section
set_option hygiene false in
local notation:40
  t:71 " / " ρ:41 " ⟶ " t':71 " / " ρ':41 =>
  Step (t, ρ) (t', ρ')
--  END DETAILS
-- 세부 설명 끝

inductive Step : Tm × Store → Tm × Store → Prop where
  -- pure STLC
-- 순수 STLC
  | appAbs {x : String} {τ₂ : Ty} {t₁ v₂ : Tm} {ρ : Store}
      (h : v₂.IsValue) :
      <{(λ x : τ₂ . t₁) v₂}> / ρ ⟶
      <{ [x := v₂] t₁ }> / ρ
  | app₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{t₁ t₂}> / ρ ⟶ <{t₁' t₂}> / ρ'
  | app₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{v₁ t₂}> / ρ ⟶ <{v₁ t₂'}> / ρ'
  -- numbers
-- 수
  | succNat {n : Nat} {ρ : Store} :
      <{ succ ~(Tm.const n) }> / ρ ⟶ Tm.const (n + 1) / ρ
  | succ {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ succ t₁ }> / ρ ⟶ <{ succ t₁' }> / ρ'
  | predConst {n : Nat} {ρ : Store} :
      <{ pred ~(Tm.const n) }> / ρ ⟶ Tm.const (n - 1) / ρ
  | pred {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ pred t₁ }> / ρ ⟶ <{ pred t₁' }> / ρ'
  | multConst {n₁ n₂ : Nat} {ρ : Store} :
      <{ ~(Tm.const n₁) * ~(Tm.const n₂) }> / ρ ⟶
      Tm.const (n₁ * n₂) / ρ
  | mult₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ t₁ * t₂ }> / ρ ⟶ <{ t₁' * t₂ }> / ρ'
  | mult₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{ v₁ * t₂ }> / ρ ⟶ <{ v₁ * t₂' }> / ρ'
  | if0Step {t₁ t₁' t₂ t₃ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ if0 t₁ then t₂ else t₃ }> / ρ ⟶
      <{ if0 t₁' then t₂ else t₃ }> / ρ'
  | if0Zero {t₂ t₃ : Tm} {ρ : Store} :
      <{ if0 0 then t₂ else t₃ }> / ρ ⟶ t₂ / ρ
  | if0Nonzero {n : Nat} {t₂ t₃ : Tm} {ρ : Store} :
      <{ if0 ~(Tm.const (n + 1)) then t₂ else t₃ }> / ρ ⟶
      t₃ / ρ
  -- references
-- 참조
  | refValue {v : Tm} {ρ : Store}
      (h : v.IsValue) :
      <{ ref v }> / ρ ⟶ Tm.loc ρ.length / ρ.concat v
  | ref_ {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ ref t₁ }> / ρ ⟶ <{ ref t₁' }> / ρ'
  | derefLoc {l : Nat} {ρ : Store}
      (h : l < ρ.length) :
      <{ !~(Tm.loc l) }> / ρ ⟶ ρ[l] / ρ
  | deref {t₁ t₁' : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ !t₁ }> / ρ ⟶ <{ !t₁' }> / ρ'
  | assign {v : Tm} {l : Nat} {ρ : Store}
      (h₁ : v.IsValue)
      (h₂ : l < ρ.length) :
      <{ ~(Tm.loc l) := v }> / ρ ⟶ <{ unit }> / ρ.set l v
  | assign₁ {t₁ t₁' t₂ : Tm} {ρ ρ' : Store}
      (h : t₁ / ρ ⟶ t₁' / ρ') :
      <{ t₁ := t₂ }> / ρ ⟶ <{ t₁' := t₂ }> / ρ'
  | assign₂ {v₁ t₂ t₂' : Tm} {ρ ρ' : Store}
      (h₁ : v₁.IsValue)
      (h₂ : t₂ / ρ ⟶ t₂' / ρ') :
      <{ v₁ := t₂ }> / ρ ⟶ <{ v₁ := t₂' }> / ρ'
end

attribute [StlcRefEval] Step.appAbs Step.app₁ Step.app₂
    Step.succ Step.succNat Step.pred Step.predConst
    Step.multConst Step.mult₁ Step.mult₂
    Step.if0Step Step.if0Zero Step.if0Nonzero
    Step.refValue Step.ref_ Step.derefLoc Step.deref Step.assign
    Step.assign₁ Step.assign₂

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation)
-- 다음 표기법의 세부 구현은 건너뛰어도 된다.
scoped notation:40
  t:71 " / " ρ:41 " ⟶ " t':71 " / " ρ':41 =>
  Step (t, ρ) (t', ρ')
scoped notation:40
  t:71 " / " ρ:41 " ⟶* " t':71 " / " ρ':41 =>
  Multi Step (t, ρ) (t', ρ')
--  END DETAILS
-- 세부 설명 끝

--  ## Typing
-- ## 타입 부여

--  The contexts assigning types to free variables are exactly the same as
--  for the STLC: partial maps from identifiers to types.
-- 자유 변수에 타입을 부여하는 문맥은 STLC에서와 같다. 식별자에서 타입으로 가는 부분 함수다.

abbrev Context := PartialMap String Ty

--  ### Store typings
-- ### 저장소 타이핑

--  Having extended our syntax and reduction rules to accommodate
--  references, our last job is to write down typing rules for the new
--  constructs (and, of course, to check that these rules are sound!).
-- 참조를 다루도록 구문과 축약 규칙을 확장했으니 이제 새 구문의 타이핑 규칙을 쓰고 그 규칙이
-- 건전한지 확인할 차례다.
--
--  Naturally, the key question is, "What is the type of a location?"
-- 자연스럽게 ‘위치의 타입은 무엇인가?’라는 질문이 나온다.
--
--  First of all, notice that this question doesn't arise when typechecking
--  terms that programmers actually write. Concrete location constants
--  arise only in terms that are the intermediate results of reduction;
--  they are not in the language that programmers write. So we only need to
--  determine the type of a location when we're in the middle of a
--  reduction sequence, e.g., trying to apply the progress or preservation
--  lemmas. Thus, even though we normally think of typing as a *static*
--  program property, it makes sense for the typing of locations to depend
--  on the *dynamic* progress of the program too.
-- 먼저 프로그래머가 실제로 작성하는 항을 타입 검사할 때는 이 문제가 생기지 않는다. 구체적인 위치
-- 상수는 프로그래머가 쓰는 언어에 없으며, 축약 도중에 얻는 중간 결과에만 나타난다. 따라서 위치의
-- 타입을 알아야 하는 때는 축약 도중, 예를 들어 진행성이나 보존 보조정리를 적용할 때뿐이다. 보통
-- 타이핑은 프로그램의 *정적* 성질이지만, 위치의 타이핑이 프로그램의 *동적* 진행 상황에도 의존하는
-- 것은 자연스럽다.
--
--  As a first try, note that when we reduce a term containing concrete
--  locations, the type of the result depends on the contents of the store
--  that we start with. For example, if we reduce the term `!(loc 1)` in
--  the store `unit, unit`, the result is `unit`; if we reduce the same
--  term in the store `unit, λX:Unit.X`, the result is `λX:Unit.X`. With
--  respect to the former store, the location `1` has type `Unit`, and with
--  respect to the latter it has type `Unit→Unit`. This observation leads
--  us immediately to a first attempt at a typing rule for locations:
-- 먼저 구체적인 위치를 포함한 항을 축약하면 결과의 타입이 처음 저장소의 내용에 달려 있다는 점에
-- 주목하자. 예를 들어 `unit, unit`에서 `!(loc 1)`을 축약하면 결과가 `unit`이지만, 같은 항을
-- `unit, λX:Unit.X`에서 축약하면 결과는 `λX:Unit.X`다. 위치 `1`의 타입은 첫 저장소에서 `Unit`,
-- 둘째 저장소에서 `Unit→Unit`이다. 이 관찰을 바탕으로 위치의 타이핑 규칙을 처음에는 다음처럼 써 볼
-- 수 있다.
--
--       Γ ⊢ ρ[l] : τ₁
--      ------------------
--      Γ ⊢ loc l : Ref τ₁
--
--  But where does `ρ` come from?
-- 그런데 `ρ`는 어디서 오는가?
--
--  That is, to find the type of a location `l`, we look up the current
--  contents of `l` in the store and calculate the type `τ₁` of the
--  contents. The type of the location is then `Ref τ₁`.
-- 위치 `l`의 타입을 구하려면 저장소에서 `l`의 현재 내용을 찾아 그 내용의 타입 `τ₁`을 계산한다.
-- 그러면 위치의 타입은 `Ref τ₁`이다.
--
--  Having begun in this way, we need to go a little further to reach a
--  consistent state. In effect, by making the type of a term depend on the
--  store, we have changed the typing relation from a three-place relation
--  (between contexts, terms, and types) to a four-place relation (between
--  contexts, *stores*, terms, and types). Since the store is, intuitively,
--  part of the context in which we calculate the type of a term, let's
--  write this four-place relation with the store to the left of the
--  turnstile: `Γ; ρ ⊢ t : τ`. Our rule for typing references now has the
--  form
-- 일관성을 유지하려면 한 걸음 더 나아가야 한다. 항의 타입이 저장소에 의존하게 되면서 타이핑 관계가
-- 문맥, 항, 타입 사이의 3항 관계에서 문맥, *저장소*, 항, 타입 사이의 4항 관계로 바뀌었다. 저장소는
-- 항의 타입을 계산하는 문맥의 일부로 볼 수 있으므로 판단 기호 왼쪽에 써서 `Γ; ρ ⊢ t : τ`로
-- 나타내자. 이제 참조의 타이핑 규칙은 다음 형태가 된다.
--
--       Γ; ρ ⊢ ρ[l] : τ₁
--      ---------------------
--      Γ; ρ ⊢ loc l : Ref τ₁
--
--  and all the rest of the typing rules in the system are extended
--  similarly with stores. (The other rules do not need to do anything
--  interesting with their stores — just pass them from premise to
--  conclusion.)
-- 다른 타이핑 규칙에도 같은 방식으로 저장소를 추가한다. (다른 규칙은 저장소를 특별히 사용하지 않고
-- 전제에서 결론으로 전달하기만 한다.)
--
--  However, this rule will not quite do. For one thing, typechecking is
--  rather inefficient, since calculating the type of a location `l`
--  involves calculating the type of the current contents `v` of `l`. If
--  `l` appears many times in a term `τ`, we will re-calculate the type of
--  `v` many times in the course of constructing a typing derivation for
--  `τ`. Worse, if `v` itself contains locations, then we will have to
--  recalculate *their* types each time they appear. Worse yet, the
--  proposed typing rule for locations may not allow us to derive anything
--  at all if the store contains a *cycle*. For example, there is no finite
--  typing derivation for the location `0` with respect to this store:
-- 하지만 이 규칙에는 문제가 있다. 먼저 위치 `l`의 타입을 구할 때마다 `l`에 들어 있는 값 `v`의
-- 타입을 계산해야 해서 비효율적이다. 항 `τ`에 `l`이 여러 번 나오면 `τ`의 타이핑 유도를 구성하면서
-- `v`의 타입도 여러 번 계산한다. `v` 자체에 위치들이 들어 있으면 그 위치가 나타날 때마다 *그
-- 타입까지* 다시 계산한다. 더 심각한 문제는 저장소에 *순환*이 있을 때 이 규칙으로는 아무것도
-- 유도하지 못할 수 있다는 것이다. 예를 들어 다음 저장소에서는 위치 `0`의 타입을 유한하게 유도할 수
-- 없다.

--  λX:Nat. (!(loc 1)) X, λX:Nat. (!(loc 0)) X

--  ### Exercise (3 stars): cyclic_store (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): cyclic_store (수동 채점) ⭐⭐⭐

--  Can you find a term whose reduction will create this particular cyclic
--  store?
-- 축약하면 바로 이 순환 저장소를 만드는 항을 찾을 수 있는가?

theorem cyclic_store:
  ∃ t,
    t / [] ⟶*
    <{ unit }> / (<{ λX:Nat. (!(loc 1)) X }> :: <{ λX:Nat. (!(loc 0)) X }> :: []) := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

--  These problems arise from the fact that our proposed typing rule for
--  locations requires us to recalculate the type of a location every time
--  we mention it in a term. But this, intuitively, should not be
--  necessary. After all, when a location is first created, we know the
--  type of the initial value that we are storing into it. Suppose we are
--  willing to enforce the invariant that the type of the value contained
--  in a given location *never changes*; that is, although we may later
--  store other values into this location, those other values will always
--  have the same type as the initial one. In other words, we always have
--  in mind a single, definite type for every location in the store, which
--  is fixed when the location is allocated. Then these intended types can
--  be collected together as a *store typing* — a finite function mapping
--  locations to types.
-- 문제의 원인은 항에서 위치를 언급할 때마다 그 타입을 다시 계산하는 규칙에 있다. 직관적으로는 이럴
-- 필요가 없다. 위치를 처음 만들 때 이미 저장할 초깃값의 타입을 알기 때문이다. 한 위치에 담긴 값의
-- 타입이 *결코 바뀌지 않는다*는 불변식을 지킨다고 하자. 이후 그 위치에 다른 값을 넣더라도 항상
-- 초깃값과 타입이 같아야 한다. 그러면 저장소의 각 위치에는 할당할 때 정한 타입 하나가 계속
-- 대응한다. 이를 모으면 위치를 타입에 대응시키는 유한 함수인 *저장소 타이핑*을 얻는다.
--
--  As with the other type systems we've seen, this conservative typing
--  restriction on allowed updates means that we will rule out as ill-typed
--  some programs that could reduce perfectly well without getting stuck.
-- 앞서 본 다른 타입 시스템과 마찬가지로 허용할 갱신을 이렇게 보수적으로 제한하면, 실제로는 막히지
-- 않고 잘 축약되는 프로그램 중 일부도 타입 오류로 제외된다.
--
--  Just as we did for stores, we will represent a store type simply as a
--  list of types: the type at index `i` records the type of the values
--  that we expect to be stored in cell `i`.
-- 저장소와 마찬가지로 저장소 타입도 단순히 타입의 리스트로 나타낸다. 인덱스 `i`의 타입은 셀 `i`에
-- 저장될 값에 기대하는 타입이다.

abbrev StoreTy := List Ty

open scoped MyGetElem
instance : MyGetElem StoreTy Nat Ty where
  getElem δ n := δ.getD n <{Unit}>

@[simp]
theorem StoreTy_get_succ_tl (hd : Ty) (tl : StoreTy) (n : Nat) :
  (hd :: tl)[n + 1] = tl[n] := by rfl

@[simp]
theorem StoreTy_get_zero_hd (hd : Ty) (tl : StoreTy) :
  (hd :: tl)[0] = hd := by rfl

--  Suppose we are given a store typing `δ` describing the store `ρ` in
--  which some term `τ` will be reduced. Then we can use `δ` to calculate
--  the type of the result of `τ` without ever looking directly at `ρ`. For
--  example, if `δ` is `Unit, Unit→Unit`, then we can immediately infer
--  that `!(loc 1)` has type `Unit→Unit`. More generally, the typing rule
--  for locations can be reformulated in terms of store typings like this:
-- 어떤 항 `τ`를 축약할 저장소 `ρ`를 기술하는 저장소 타이핑 `δ`가 주어졌다고 하자. `ρ`를 직접
-- 살펴보지 않고도 `δ`로 `τ`의 결과 타입을 계산할 수 있다. 예를 들어 `δ`가 `Unit, Unit→Unit`이면
-- `!(loc 1)`의 타입이 `Unit→Unit`임을 바로 알 수 있다. 일반적으로 위치의 타이핑 규칙을 저장소
-- 타이핑으로 다시 쓰면 다음과 같다.
--
--           l < δ.length
--      -----------------------
--      Γ; δ ⊢ loc l : Ref δ[l]
--
--  That is, as long as `l` is a valid location, we can compute the type of
--  `l` just by looking it up in `δ`. Typing is again a four-place
--  relation, but it is parameterized on a store *typing* rather than a
--  concrete store. The rest of the typing rules are analogously augmented
--  with store typings.
-- 즉 `l`이 유효한 위치이면 `δ`에서 `l`을 조회하는 것만으로 타입을 구할 수 있다. 타이핑은 여전히
-- 4항 관계지만 이제 구체적인 저장소 대신 저장소 *타이핑*을 받는다. 나머지 타이핑 규칙에도 같은
-- 방식으로 저장소 타이핑을 추가한다.

--  ### The Typing Relation
-- ### 타이핑 관계

--  We can now formalize the typing relation for the STLC with references.
--  Here, again, are the rules we're adding to the base STLC (with numbers
--  and `Unit`):
-- 이제 참조를 갖춘 STLC의 타이핑 관계를 형식화할 수 있다. 자연수와 `Unit`이 있는 기본 STLC에
-- 추가할 규칙을 다시 적으면 다음과 같다.
--
--           l < δ.length
--      -----------------------  (loc)
--      Γ; δ ⊢ loc l : Ref δ[l]
--
--          Γ; δ ⊢ t₁ : τ₁
--      ----------------------   (ref)
--      Γ; δ ⊢ ref t₁ : Ref τ₁
--
--        Γ; δ ⊢ t₁ : Ref τ₁
--        ------------------     (deref)
--        Γ; δ ⊢ !t₁ : τ₁
--
--        Γ; δ ⊢ t₁ : Ref τ₂
--          Γ; δ ⊢ t₂ : τ₂
--      ----------------------   (assign)
--      Γ; δ ⊢ t₁ := t₂ : Unit

inductive HasType (δ : StoreTy) : Context → Tm → Ty → Prop where
  -- pure STLC
-- 순수 STLC
  | var {Γ : Context} {x : String} {τ₁ : Ty}
      (h : Γ[x] = some τ₁) :
      <{ Γ / δ ⊢ ~(Tm.var x) ⦂ τ₁ }>
  | abs {Γ : Context} {x : String} {τ₁ τ₂ : Ty} {t₁ : Tm}
      (h : <{ x ↦ τ₂ ; Γ / δ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ / δ ⊢ λ x : τ₂ . t₁ ⦂ τ₂ → τ₁ }>
  | app {Γ : Context} {τ₁ τ₂ : Ty} {t₁ t₂ : Tm}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ τ₂ → τ₁ }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ / δ ⊢ t₁ t₂ ⦂ τ₁ }>
  -- numbers
-- 수
  | const {Γ : Context} {n : Nat} :
      <{ Γ / δ ⊢ ~(Tm.const n) ⦂ Nat }>
  | succ {Γ : Context} {t₁ : Tm}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ / δ ⊢ succ t₁ ⦂ Nat }>
  | pred {Γ : Context} {t₁ : Tm}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Nat }>) :
      <{ Γ / δ ⊢ pred t₁ ⦂ Nat }>
  | mult {Γ : Context} {t₁ t₂ : Tm}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Nat }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ Nat }>) :
      <{ Γ / δ ⊢ t₁ * t₂ ⦂ Nat }>
  | ite0 {Γ : Context} {t₁ t₂ t₃ : Tm} {τ : Ty}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Nat }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ }>)
      (h₃ : <{ Γ / δ ⊢ t₃ ⦂ τ }>) :
      <{ Γ / δ ⊢ if0 t₁ then t₂ else t₃ ⦂ τ }>
  -- unit
-- 단위 타입
  | unit {Γ : Context} :
      <{ Γ / δ ⊢ unit ⦂ Unit }>
  -- references
-- 참조
  | loc_ {Γ : Context} {l : Nat}
      (h : l < δ.length) :
      <{ Γ / δ ⊢ ~(Tm.loc l) ⦂ Ref ~(δ[l]) }>
  | ref_ {Γ : Context} {t₁ : Tm} {τ₁ : Ty}
      (h : <{ Γ / δ ⊢ t₁ ⦂ τ₁ }>) :
      <{ Γ / δ ⊢ ref t₁ ⦂ Ref τ₁ }>
  | deref {Γ : Context} {t₁ : Tm} {τ₁ : Ty}
      (h : <{ Γ / δ ⊢ t₁ ⦂ Ref τ₁ }>) :
      <{ Γ / δ ⊢ !t₁ ⦂ τ₁ }>
  | assign {Γ : Context} {t₁ t₂ : Tm} {τ₂ : Ty}
      (h₁ : <{ Γ / δ ⊢ t₁ ⦂ Ref τ₂ }>)
      (h₂ : <{ Γ / δ ⊢ t₂ ⦂ τ₂ }>) :
      <{ Γ / δ ⊢ t₁ := t₂ ⦂ Unit }>

attribute [StlcRefTyping] HasType.var HasType.abs HasType.app
    HasType.const HasType.succ HasType.pred HasType.mult
    HasType.ite0 HasType.unit
    HasType.loc_ HasType.ref_ HasType.deref HasType.assign

--  THE FOLLOWING DETAILS CAN BE SKIPPED (Notation encoding)
-- 다음 표기법의 내부 구현은 건너뛰어도 된다.
open Lean PrettyPrinter StlcCommon.Delab in
@[app_unexpander HasType]
def HasType.unexpand : Unexpander
  | `($_ $δ $Γ $t $T) => do
      let Γ' ← unexpandCtx Γ
      `(<{ $Γ':stlcCtx / $δ ⊢ $(getTm t):stlcTm ⦂ $(getTy T):stlcTy }>)
  | _ => throw ()
--  END DETAILS
-- 세부 설명 끝

--  Of course, these typing rules will accurately predict the results of
--  reduction only if the concrete store used during reduction actually
--  conforms to the store typing that we assume for purposes of
--  typechecking. This proviso exactly parallels the situation with free
--  variables in the basic STLC: the substitution lemma promises that, if
--  `Γ / δ ⊢ t : T`, then we can replace the free variables in `τ` with
--  values of the types listed in `Γ` to obtain a closed term of type `τ`,
--  which, by the type preservation theorem will reduce to a final result
--  of type `τ` if it yields any result at all. We will see below how to
--  formalize an analogous intuition for stores and store typings.
-- 물론 축약에 쓰는 실제 저장소가 타입 검사에서 가정한 저장소 타이핑을 따를 때만 이 규칙들이 축약
-- 결과를 정확히 예측한다. 이는 기본 STLC에서 자유 변수를 다룰 때와 정확히 대응한다. 치환
-- 보조정리에 따르면 `Γ / δ ⊢ t : T`일 때 `τ`의 자유 변수를 `Γ`가 지정한 타입의 값으로 바꿔 타입이
-- `τ`인 닫힌 항을 얻을 수 있다. 타입 보존 정리에 따라 그 항이 최종 결과를 낸다면 그 결과의 타입도
-- `τ`다. 저장소와 저장소 타이핑에 대해서도 이와 유사한 직관을 어떻게 형식화하는지 아래에서
-- 살펴본다.
--
--  However, for purposes of typechecking the terms that programmers
--  actually write, we do not need to do anything tricky to guess what
--  store typing we should use. Concrete locations arise only in terms that
--  are the intermediate results of reduction; they are not in the language
--  that programmers write. Thus, we can simply typecheck the programmer's
--  terms with respect to the *empty* store typing. As reduction proceeds
--  and new locations are created, we will always be able to see how to
--  extend the store typing by looking at the type of the initial values
--  being placed in newly allocated cells; this intuition is formalized in
--  the statement of the type preservation theorem below.
-- 프로그래머가 실제 작성하는 항을 검사할 때는 어느 저장소 타이핑을 쓸지 애써 추측할 필요가 없다.
-- 구체적인 위치는 축약 도중의 항에만 나타나고 프로그래머가 쓰는 언어에는 없다. 따라서 프로그래머의
-- 항은 *빈* 저장소 타이핑에서 검사하면 된다. 축약이 진행되어 새 위치가 생길 때마다 새 셀에 넣는
-- 초깃값의 타입을 보면 저장소 타이핑을 어떻게 확장할지 알 수 있다. 아래의 타입 보존 정리가 이
-- 직관을 형식화한다.

--  ## Properties
-- ## 성질

--  Our final task is to check that standard type safety properties
--  continue to hold for the STLC with references. The progress theorem
--  ("well-typed terms are not stuck") can be stated and proved almost as
--  for the STLC; we just need to add a few straightforward cases to the
--  proof to deal with the new constructs, so let's get it out of the way
--  first. The preservation theorem is a bit more interesting, and takes
--  some more work to state correctly.
-- 끝으로 참조를 갖춘 STLC에서도 표준적인 타입 안전성 성질이 성립하는지 확인한다. 진행성
-- 정리(‘타입이 올바른 항은 막히지 않는다’)는 기본 STLC에서와 거의 같은 명제와 증명을 쓴다. 새
-- 구문에 해당하는 간단한 경우 몇 개만 추가하면 되므로 먼저 처리하자. 보존 정리는 조금 더 흥미롭고,
-- 명제를 정확히 쓰는 데도 더 손이 간다.

--  ### Well-Typed Stores
-- ### 타입이 올바른 저장소

--  Since we have extended both the reduction relation (with initial and
--  final stores) and the typing relation (with a store typing), we need
--  some way of relating the two. Consider trying to state progress using
--  only the two relations as they stand, with no connection between `ρ`
--  and `δ`: this is wrong:
-- 축약 관계에는 처음과 끝의 저장소를, 타이핑 관계에는 저장소 타이핑을 추가했으므로 둘을 연결할
-- 방법이 필요하다. `ρ`와 `δ`의 관계를 명시하지 않고 두 관계만으로 진행성을 기술해 보면 다음처럼
-- 잘못된 명제를 얻는다.

sf_expect_failure_in
  theorem progress_wrong (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
      (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>) :
      (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by

--  The trouble is that `hTy` says nothing about the actual store `ρ` we're
--  reducing against. For example, take `δ[0] = Nat`, so that `!(loc 0)` is
--  well typed at type `Nat`; but take `ρ` to be the empty store, so that
--  `ρ[0]` is undefined. Then `!(loc 0)` is stuck: it isn't a value, and it
--  can't take a step either, since there's no location `0` in `ρ` to look
--  up. We need to rule this out by requiring that `ρ` actually satisfies
--  the assumptions `δ` makes about it. We say that a store `ρ` is *well
--  typed* with respect to a store typing `δ` if the term at each location
--  `l` in `ρ` has the type at location `l` in `δ`. Since only closed terms
--  ever get stored in locations (why?), it suffices to type them in the
--  empty context. The following definition of `StoreWellTyped` formalizes
--  this:
-- 문제는 `hTy`가 실제 축약에 쓰는 저장소 `ρ`에 관해서는 아무것도 보장하지 않는다는 점이다. 예를
-- 들어 `δ[0] = Nat`이면 `!(loc 0)`은 타입 `Nat`을 갖지만 `ρ`가 비어 있으면 `ρ[0]`은 정의되지
-- 않는다. 이때 `!(loc 0)`은 값도 아니고 `ρ`에 조회할 위치 `0`도 없어 막힌다. 이를 배제하려면 `ρ`가
-- 실제로 `δ`의 가정을 만족해야 한다. `ρ`의 각 위치 `l`에 있는 항이 `δ`의 위치 `l`에 지정된 타입을
-- 가지면 저장소 `ρ`는 저장소 타이핑 `δ`에 대해 *타입이 올바르다*고 한다. 위치에 저장되는 것은 닫힌
-- 항뿐이므로(왜일까?) 빈 문맥에서 타입을 검사하면 충분하다. 이를 형식화한 정의가 `StoreWellTyped`다.

def StoreWellTyped (δ:StoreTy) (ρ:Store) :=
  δ.length = ρ.length ∧
  (∀ (l : Nat), l < ρ.length → <{ ∅ / δ ⊢ ~(ρ[l]) ⦂ ~(δ[l]) }>)

--  Informally, we will write `δ ⊢ ρ` for `StoreWellTyped δ ρ`.
-- 비형식적으로 `StoreWellTyped δ ρ`를 `δ ⊢ ρ`라고 쓰겠다.

scoped notation:40 δ:41 " ⊢ " ρ:41 => StoreWellTyped δ ρ

--  Intuitively, a store `ρ` is consistent with a store typing `δ` if every
--  value in the store has the type predicted by the store typing. The only
--  subtle point is the fact that, when typing the values in the store, we
--  supply the very same store typing to the typing relation. This allows
--  us to type circular stores like the one we saw above.
-- 직관적으로 저장소 `ρ`의 모든 값이 저장소 타이핑 `δ`가 지정한 타입을 가지면 둘은 일치한다. 주의할
-- 점은 저장된 값의 타입을 판단할 때 타이핑 관계에 똑같은 저장소 타이핑을 준다는 것이다. 덕분에
-- 앞에서 본 순환 저장소에도 타입을 부여할 수 있다.

--  ### Exercise (3 stars): store_not_unique ⭐⭐⭐
-- ### 연습문제(별 3개): store_not_unique ⭐⭐⭐

--  Can you find a store `ρ`, and two different store typings `δ₁` and `δ₂`
--  such that both `δ₁ ⊢ ρ` and `δ₂ ⊢ ρ`?
-- 한 저장소 `ρ`와 서로 다른 두 저장소 타이핑 `δ₁`, `δ₂`를 찾아 `δ₁ ⊢ ρ`와 `δ₂ ⊢ ρ`가 모두 성립하게
-- 할 수 있는가?

theorem store_not_unique:
  exists ρ, exists δ₁, exists δ₂,
    δ₁ ⊢ ρ ∧ δ₂ ⊢ ρ ∧ δ₁ ≠ δ₂ := by
  sorry

--  ### Progress
-- ### 진행성

--  The Progress proof is very similar to the one for the STLC, with a few
--  new cases for the new syntactic constructs. The `deref` and `assign`
--  cases are where `hStoreTy` comes in.
-- 진행성 증명은 STLC의 증명과 매우 비슷하며 새 구문을 위한 경우만 몇 개 추가된다. `hStoreTy`는
-- `deref`와 `assign` 경우에 쓰인다.

theorem progress (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ) :
  (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by
    have ⟨hLen, _⟩ := hStoreTy
    generalize heq : (∅ : Context) = Γ at hTy
    induction hTy with (subst_vars; first
      | contradiction
      -- discharge cases where `t` is obviously a value
-- `t`가 값임이 자명한 경우를 해결한다.
      | try (left; constructor; done))
    | app h₁ _ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂ is a value
-- t₂가 값인 경우
        | inl hv₂ =>
          cases hv₁ <;> try contradiction
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
        -- t₂ steps
-- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨t₂', ρ', hs₂⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | succ h ih
    | pred h ih =>
      -- these two cases are the same
-- 두 경우는 같은 방식으로 처리한다.
      right; cases ih (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv =>
        cases hv <;> try contradiction
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | mult h₁ h₂ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂ is a value
-- t₂가 값인 경우
        | inl hv₂ =>
          cases hv₁ <;> try contradiction
          cases hv₂ <;> try contradiction
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
        -- t₂ steps
-- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨t₂', ρ', hs₂⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ite0 h₁ _ _ ih₁ _ _ =>
      right; cases ih₁ (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv₁ =>
        cases hv₁ with (try contradiction)
        | nat n =>
          cases n <;> (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ref_ _ ih =>
      right; cases ih (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv =>
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | deref h ih =>
      right; cases ih (by rfl) with
      -- t₁ is a value; its typing tells us `l < δ.length`, and
      -- `hLen` turns this into `l < ρ.length`, so `ρ[l]` is
      -- actually defined and we can step to it
-- t₁은 값이고 타이핑에서 `l < δ.length`를 얻는다. `hLen`으로 `l < ρ.length`를 얻으므로 `ρ[l]`이
-- 실제로 정의되며 그 값으로 한 단계 축약할 수 있다.
      | inl hv =>
        cases hv with (inversion h)
        | loc_ l => exists ρ[l], ρ; apply Step.derefLoc; lia
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs =>
        have ⟨t₁', ρ', hs⟩ := hs
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | @assign _ _ t₂ _ h₁ _ ih₁ ih₂ =>
      right; cases ih₁ (by rfl) with
      -- t₁ is a value
-- t₁이 값인 경우
      | inl hv₁ =>
        cases ih₂ (by rfl) with
        -- t₂ is a value
-- t₂가 값인 경우
        | inl hv₂ =>
          -- as in `deref`, `hLen` turns `l < δ.length` into
          -- `l < ρ.length`, so `ρ.set l t₂` is well defined
-- `deref`에서와 같이 `hLen`으로 `l < δ.length`에서 `l < ρ.length`를 얻으므로 `ρ.set l t₂`가 잘
-- 정의된다.
          cases hv₁ with (inversion h₁)
          | loc_ l => exists <{ unit }>, ρ.set l t₂; apply Step.assign hv₂; lia
        -- t₂ steps
-- t₂가 한 단계 축약된다.
        | inr hs₂ =>
          have ⟨_, _, _⟩ := hs₂
          apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      -- t₁ steps
-- t₁이 한 단계 축약된다.
      | inr hs₁ =>
        have ⟨t₁', ρ', hs₁⟩ := hs₁
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval

--  This proof is pretty long, and many of the cases are repetitive. With
--  judicious use of automation, we can make it much shorter:
-- 증명이 꽤 길고 비슷한 경우가 많다. 자동화를 적절히 사용하면 훨씬 짧아진다.

theorem progress_shorter (δ : StoreTy) (t : Tm) (τ : Ty) (ρ : Store)
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ) :
  (t.IsValue ∨ ∃ t' ρ', t / ρ ⟶ t' / ρ') := by
    have ⟨hLen, _⟩ := hStoreTy
    generalize heq : (∅ : Context) = Γ at hTy
    induction hTy with (
      subst_vars; first
      | contradiction
      -- discharge cases where `t` is obviously a value
-- `t`가 값임이 자명한 경우를 해결한다.
      | (left; constructor; done)
      -- otherwise, `t` steps
-- 그렇지 않으면 `t`가 한 단계 축약된다.
      | (right
         -- we want to apply our inductive hypothesis, but we can't
         -- name it in our automation. Instead we restate the result
         -- we want and use `solve_by_elim` to figure out how to
         -- prove it using the unnamed `ih`
-- 귀납 가설을 적용하고 싶지만 자동화 안에서 그 이름을 쓸 수 없다. 원하는 결론을 다시 쓰고
-- `solve_by_elim`이 이름 없는 `ih`를 이용한 증명을 찾게 한다.
         (obtain hv | ⟨t', ρ', hs⟩ : Tm.IsValue _ ∨ ∃ t' ρ', _ / ρ ⟶ t' / ρ' := by
           solve_by_elim) <;>
         -- handle simple cases where `t`'s type gives us
         -- one possible value
-- `t`의 타입으로 가능한 값이 하나로 정해지는 간단한 경우를 처리한다.
         try
           (try (cases hv <;> try contradiction)) <;>
           (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)))
    | app h₁ _ _ ih₂ =>
      cases hv <;> inversion h₁
      obtain hv₂ | ⟨t₂', ρ', hs₂⟩ := ih₂ (by rfl) <;>
      (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
    | mult h₁ h₂ _ ih₂ =>
      cases hv <;> try contradiction
      cases ih₂ (by rfl) with
      | inl hv₂ =>
        cases hv₂ <;> try contradiction
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
      | inr hs₂ =>
        have ⟨t₂', ρ', hs₂⟩ := hs₂
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval
    | ite0 h₁ =>
      cases hv with (inversion h₁)
      | nat n =>
        cases n <;>
        (apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval)
    | deref h =>
      cases hv <;> inversion h
      apply Exists.intro; apply Exists.intro; apply Step.derefLoc; lia
    | assign h₁ _ _ ih₂ =>
      cases hv <;> inversion h₁
      cases ih₂ (by rfl) with
      | inl hv₂ =>
        apply Exists.intro; apply Exists.intro; apply Step.assign hv₂; lia
      | inr hs₂ =>
        have ⟨t₂', ρ', hs₂⟩ := hs₂
        apply Exists.intro; apply Exists.intro; solve_by_elim using StlcRefEval

--  ### Extending Store Typings
-- ### 저장소 타이핑의 확장

--  Having proved progress, let's turn our attention to preservation. Here
--  is a first attempt at stating it, using the `StoreWellTyped` relation
--  we just defined:
-- 진행성을 증명했으니 보존을 살펴보자. 방금 정의한 `StoreWellTyped` 관계를 사용해 명제를 처음에는
-- 다음처럼 써 볼 수 있다.

sf_expect_failure_in
  theorem preservation_wrong (δ : StoreTy) (τ : Ty) (t t' : Tm) (ρ ρ' : Store) :
    <{ ∅ / δ ⊢ t ⦂ τ }> →
    t / ρ ⟶ t' / ρ' →
    δ ⊢ ρ →
    <{ ∅ / δ ⊢ t' ⦂ τ }> := by

--  This statement is fine for all of the reduction rules except the
--  allocation rule `refValue`. The problem is that this rule yields a
--  store with a larger domain than the initial store, which falsifies the
--  conclusion of the above statement: if `ρ'` includes a binding for a
--  fresh location `l`, then `l` cannot be in the domain of `δ`, and it
--  will not be the case that `t'` (which definitely mentions `l`) is
--  typable under `δ`.
-- 할당 규칙 `refValue`를 제외한 모든 축약 규칙에서는 이 명제가 성립한다. 할당 후의 저장소는
-- 정의역이 더 넓어서 결론이 깨진다. `ρ'`에 새 위치 `l`에 대한 바인딩이 있으면 `l`은 `δ`의 정의역에
-- 없으므로 `l`을 반드시 포함하는 `t'`에는 `δ` 아래에서 타입을 부여할 수 없다.
--
--  Evidently, since the store can increase in size during reduction, we
--  need to allow the store *typing* to grow during reduction as well. This
--  motivates the following definition. We say that the store type `δ'`
--  *extends* `δ` if `δ'` is just `δ` with some new types added to the end.
-- 축약 도중 저장소가 커질 수 있으므로 저장소 *타이핑*도 함께 커질 수 있어야 한다. 이를 위해 다음과
-- 같이 정의한다. 저장소 타입 `δ'`가 `δ` 끝에 새 타입 몇 개를 붙인 것이면 `δ'`가 `δ`를 *확장한다*고
-- 한다.

inductive Extends : StoreTy → StoreTy → Prop where
  | nil (δ' : StoreTy) : Extends δ' []
  | cons (τ : Ty) {δ' δ : StoreTy} (h : Extends δ' δ) :
      Extends (τ::δ') (τ::δ)

attribute [StlcRefTyping] Extends.nil Extends.cons

--  For example, the store typing `[Nat]` with a single location of type
--  `Nat` extends the empty store typing.
-- 예를 들어 타입이 `Nat`인 위치 하나를 갖는 저장소 타이핑 `[Nat]`은 빈 저장소 타이핑을 확장한다.
--
--  We'll need a few technical lemmas about extended contexts. First,
--  looking up a type in an extended store typing yields the same result as
--  in the original:
-- 확장된 문맥에 대한 보조정리가 몇 개 필요하다. 먼저 원래 저장소 타이핑에 있던 타입을 확장된
-- 타이핑에서 조회해도 결과는 같다.

theorem extends_lookup {l : Nat} {δ δ' : StoreTy}
  (h₁ : l < δ.length)
  (h₂ : Extends δ' δ) :
  δ'[l] = δ[l] := by

    induction δ generalizing l δ' with
    | nil => simp_all
    | cons hd tl ih =>
      cases δ' with
      | nil => inversion h₂
      | cons hd' tl' =>
        inversion h₂
        cases l with
        | zero => rfl
        | succ l =>
          simp only [StoreTy_get_succ_tl]; apply ih
          · simp_all
          · assumption

--  Next, if `δ'` extends `δ`, the length of `δ'` is at least that of `δ`.
-- 다음으로 `δ'`가 `δ`를 확장하면 `δ'`의 길이는 `δ`의 길이 이상이다.

theorem length_extends {l : Nat} {δ δ' : StoreTy}
  (h₁ : l < δ.length)
  (h₂ : Extends δ' δ) :
  l < δ'.length := by
    induction h₂ generalizing l with
    | nil => simp_all
    | cons τ h ih =>
        simp only [List.length_cons]
        cases l with
        | zero => lia
        | succ l' =>
          apply Nat.succ_lt_succ; apply ih
          simp_all

--  Finally, `δ ++ δ'` extends `δ`, and `Extends` is reflexive.
-- 마지막으로 `δ ++ δ'`는 `δ`를 확장하고, `Extends`는 반사적이다.

theorem extends_app (δ δ' : StoreTy) : Extends (δ ++ δ') δ := by
  induction δ generalizing δ' <;> apply_rules using StlcRefTyping

theorem extends_refl (δ : StoreTy) : Extends δ δ := by
  induction δ <;> apply_rules using StlcRefTyping

--  ### Preservation
-- ### 보존성

--  We can now give the correct statement of the type preservation
--  property:
-- 이제 타입 보존 성질을 정확히 기술할 수 있다.

def preservation_theorem {δ : StoreTy} {t t' : Tm} {τ : Ty} {ρ ρ' : Store} :=
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>) →
  (hStoreTy : δ ⊢ ρ) →
  (hEval : t / ρ ⟶ t' / ρ') →
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ')

--  Note that the preservation theorem merely asserts that there is *some*
--  store typing `δ'` extending `δ` (i.e., agreeing with `δ` on the values
--  of all the old locations) such that the new term `t'` is well typed
--  with respect to `δ'`; it does not tell us exactly what `δ'` is. It is
--  intuitively clear, of course, that `δ'` is either `δ` or else exactly
--  `δ ++ [τ₁]`, where `τ₁` is the type of the value `v₁` in the extended
--  store `ρ ++ [v₁]`, but stating this explicitly would complicate the
--  statement of the theorem without making it any more useful: the weaker
--  version above is already in the right form (because its conclusion
--  implies its hypothesis) to "turn the crank" repeatedly and conclude
--  that every *sequence* of reduction steps preserves well-typedness.
--  Combining this with the progress property, we obtain the usual
--  guarantee that "well-typed programs never go wrong."
-- 보존 정리가 보장하는 것은 `δ`를 확장하는(기존 모든 위치에서 `δ`와 일치하는) *어떤* 저장소 타이핑
-- `δ'`가 있어 새 항 `t'`의 타입이 `δ'`에 대해 올바르다는 사실이다. 어느 `δ'`인지는 명시하지
-- 않는다. 물론 직관적으로 `δ'`는 `δ`이거나 정확히 `δ ++ [τ₁]`이다. 여기서 `τ₁`은 확장된 저장소
-- `ρ ++ [v₁]`의 값 `v₁`의 타입이다. 이를 명시해도 정리의 활용도는 그대로인데 명제만 복잡해진다.
-- 위의 약한 정리도 결론이 다음 단계의 가정을 함의하므로 반복해서 적용할 수 있다. 이로써 어떤 축약
-- *열*을 따라서도 타입이 보존된다는 결론을 얻는다. 이를 진행성과 결합하면 ‘타입이 올바른
-- 프로그램은 잘못된 상태에 빠지지 않는다’는 통상적인 보장을 얻는다.
--
--  In order to prove this, we'll need a few lemmas, as usual.
-- 증명에는 늘 그렇듯 보조정리가 몇 가지 필요하다.

--  #### Substitution Lemma
-- #### 치환 보조정리

--  First, we need an easy extension of the standard substitution lemma,
--  along with the same machinery about context invariance that we used in
--  the proof of the substitution lemma for the STLC.
-- 먼저 표준 치환 보조정리를 조금 확장해야 한다. STLC의 치환 보조정리를 증명할 때 쓴 문맥 불변성에
-- 관한 결과도 그대로 필요하다.

theorem weakening {Γ Γ' : Context} {δ : StoreTy} {t : Tm} {τ: Ty}
    (hi : Γ ⊆ Γ')
    (ht : <{ Γ / δ ⊢ t ⦂ τ }>) :
     <{ Γ' / δ ⊢ t ⦂ τ }> := by
  induction ht generalizing Γ' with (apply_rules [PartialMap.update_subset] using StlcRefTyping)

theorem weakening_empty {Γ : Context} {δ : StoreTy} {t : Tm} {τ: Ty}
    (ht :<{ ∅ / δ ⊢ t ⦂ τ }>) :
    <{ Γ / δ ⊢ t ⦂ τ }> := by
  apply weakening (Γ := ∅)
  · intros x b contra
    contradiction
  · assumption

theorem substitution_preserves_typing (Γ : Context) (δ : StoreTy) (x : String)
    (τ₁ : Ty) (t v : Tm) (τ : Ty)
    (ht : <{ x ↦ τ₁ ; Γ / δ⊢ t ⦂ τ }>)
    (hv : <{ ∅ / δ ⊢ v ⦂ τ₁ }>) :
    <{ Γ / δ ⊢ [x := v] t ⦂ τ }> := by
  induction t generalizing Γ τ with (
    rw [subst]; try (inversion ht; apply_rules using StlcRefTyping; done))
    | var y =>
        inversion ht with | _ h =>
        by_cases h₁ : x = y
        · subst h₁; simp at h; subst h;
          apply weakening_empty at hv
          simp; assumption
        · rw [PartialMap.update_neq] at h <;> simp_all
          apply_rules using StlcRefTyping
    | abs y _ _ ih =>
        inversion ht with | _ h =>
        by_cases h₁ : x = y
        · simp_all [PartialMap.update_shadow]; apply_rules using StlcRefTyping
        · rw [PartialMap.update_permute] at h
          · simp_all; apply_rules using StlcRefTyping
          · lia

--  #### Assignment Preserves Store Typing
-- #### 대입은 저장소 타이핑을 보존한다

--  Next, we must show that replacing the contents of a cell in the store
--  with a new value of appropriate type does not change the overall type
--  of the store. (This is needed for the `assign` rule.)
-- 다음으로 저장소 셀의 내용을 적절한 타입의 새 값으로 바꿔도 전체 저장소의 타입은 변하지 않음을
-- 보여야 한다. (`assign` 규칙에 필요하다.)

theorem assign_pres_store_typing {δ : StoreTy} {ρ : Store} {l : Nat} {t : Tm}
  (hLen : l < ρ.length)
  (hStoreTy : δ ⊢ ρ)
  (hTy : <{ ∅ / δ ⊢ t ⦂ ~(δ[l]) }>) :
  δ ⊢ ρ.set l t := by
    have ⟨h₁, h₂⟩ := hStoreTy
    constructor
    · simp_all [List.length_set]
    · intro l' hLen'
      by_cases h₁ : l' = l
      · subst_vars
        rw [Store_get_set_eq] <;> assumption
      · rw [Store_get_set_neq] <;> try assumption
        apply h₂
        simp_all [List.length_set]

--  #### Weakening for Stores
-- #### 저장소의 약화

--  Finally, we need a lemma on store typings, stating that, if a store
--  typing is extended with a new location, the extended one still allows
--  us to assign the same types to the same terms as the original.
-- 끝으로 저장소 타이핑에 새 위치를 추가해도 원래 타입을 부여할 수 있던 항에는 여전히 같은 타입을
-- 부여할 수 있다는 보조정리가 필요하다.

theorem store_weakening {Γ : Context} {δ δ' : StoreTy} {t : Tm} {τ : Ty}
  (hExt : Extends δ' δ)
  (hTy : <{ Γ / δ ⊢ t ⦂ τ }>) :
  <{ Γ / δ' ⊢ t ⦂ τ }> := by
    induction hTy with (try (apply_rules using StlcRefTyping; done))
    | loc_ h =>
        rw [←extends_lookup] <;> try assumption
        apply HasType.loc_
        apply length_extends <;> assumption

--  We can use the `store_weakening` lemma to prove that if a store is well
--  typed with respect to a store typing, then the store extended with a
--  new term `t₁` will still be well typed with respect to the store typing
--  extended with `t₁`'s type, `τ₁`.
-- `store_weakening` 보조정리를 적용하면 다음 사실을 증명할 수 있다. 저장소가 어느 저장소 타이핑에
-- 대해 타입이 올바르고 여기에 새 항 `t₁`을 추가하면, `t₁`의 타입 `τ₁`을 추가한 저장소 타이핑에
-- 대해서도 확장된 저장소의 타입이 올바르다.

theorem store_well_typed_app {δ : StoreTy} {ρ : Store} {t₁ : Tm} {τ₁ : Ty}
  (hStoreTy : δ ⊢ ρ)
  (hTy : <{ ∅ / δ ⊢ t₁ ⦂ τ₁ }>) :
  (δ.concat τ₁) ⊢ (ρ.concat t₁) := by
    have ⟨h₁, h₂⟩ := hStoreTy
    simp_all only [List.concat_eq_append]
    constructor
    · simp_all
    · simp_all only [List.length_append, List.length_cons, List.length_nil, Nat.zero_add]
      intro l hl
      inversion hl with
      | refl =>
          apply store_weakening <;> try assumption
          apply extends_app
          simp_all [MyGetElem.getElem]
      | step hl =>
          apply store_weakening <;> try assumption
          · apply extends_app
          · have hl' : l < ρ.length := by lia
            simp_all [MyGetElem.getElem, List.getElem?_append_left]

--  #### The Proof!
-- #### 보존 증명

--  Now that we've got everything set up right, the proof of preservation
--  is actually quite straightforward. Where progress's `deref` and
--  `assign` cases only needed a location to *exist* in the store, these
--  cases of preservation need to know that its *contents* actually have
--  the type `δ` claims for it.
-- 필요한 준비를 마쳤으므로 보존 증명 자체는 비교적 간단하다. 진행성 증명의 `deref`와 `assign`
-- 경우에는 위치가 저장소에 *존재한다*는 사실만 필요했다. 보존 증명의 두 경우에는 그 위치의
-- *내용*이 실제로 `δ`가 지정한 타입이라는 사실도 필요하다.

theorem preservation {δ : StoreTy} {t t' : Tm} {τ : Ty} {ρ ρ' : Store}
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ)
  (hEval : t / ρ ⟶ t' / ρ') :
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ') := by

    generalize heq : (∅ : Context) = Γ at hTy
    -- discharge the goals where `t` doesn't step
-- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
    induction hTy generalizing t' with (
      subst_vars; try (inversion hEval; done))
    | app h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | appAbs =>
        inversion h₁ with | abs h =>
        exists δ; constructor
        apply extends_refl; constructor
        apply_rules [substitution_preserves_typing, extends_refl]
          using StlcRefTyping
        assumption
      | app₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | app₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | succ _ ih =>
      inversion hEval with
      | succNat =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | succ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | pred _ ih =>
      inversion hEval with
      | predConst =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | pred hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | mult h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | multConst =>
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        assumption
      | mult₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | mult₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | ite0 _ h₂ h₃ ih₁ _ _ =>
      inversion hEval with
      | if0Step hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        constructor <;> solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | if0Zero =>
        exists δ; constructor
        apply extends_refl; constructor <;> assumption
      | if0Nonzero =>
        exists δ; constructor
        apply extends_refl; constructor <;> assumption
    | @ref_ _ _ τ₁ h ih =>
      inversion hEval with
      | refValue =>
        exists δ.concat τ₁; constructor
        · rw [List.concat_eq_append]; apply extends_app
        · constructor
          · have h : <{Ref τ₁}> = <{Ref ~((δ.concat τ₁)[ρ.length])}> := by
              simp_all [StoreWellTyped, MyGetElem.getElem]
            rw [h]
            constructor
            simp [StoreWellTyped] at hStoreTy ⊢; lia
          · apply store_well_typed_app <;> assumption
      | ref_ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | deref h ih =>
      inversion hEval with
      | derefLoc hl =>
        inversion h
        exists δ; constructor
        apply extends_refl; constructor
        -- `h₂` is exactly the fact that `ρ[l]` has the type
        -- `δ` claims for it
-- `h₂`는 바로 `ρ[l]`이 `δ`가 지정한 타입이라는 사실이다.
        have ⟨h₁, h₂⟩ := hStoreTy
        apply h₂ <;> assumption
        assumption
      | deref hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
    | assign h₁ h₂ ih₁ ih₂ =>
      inversion hEval with
      | assign _ hl =>
        inversion h₁
        exists δ; constructor
        apply extends_refl; constructor
        constructor
        -- `assign_pres_store_typing` needs the new value's type
        -- to match `δ[l]`
-- `assign_pres_store_typing`을 쓰려면 새 값의 타입이 `δ[l]`과 일치해야 한다.
        apply assign_pres_store_typing <;> assumption
      | assign₁ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₁ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption
      | assign₂ _ hs =>
        have ⟨δ', hExt, hTy', hStoreTy'⟩ := ih₂ hs rfl
        exists δ'; constructor
        assumption; constructor
        solve_by_elim [store_weakening] using StlcRefTyping
        assumption

--  This proof is pretty long, and once again, with judicious use of
--  automation, we can make it much shorter:
-- 이 증명도 꽤 길지만 자동화를 적절히 사용하면 훨씬 짧게 쓸 수 있다.

theorem preservation_shorter {δ : StoreTy} {t t' : Tm} {τ : Ty}
  {ρ ρ' : Store}
  (hTy : <{ ∅ / δ ⊢ t ⦂ τ }>)
  (hStoreTy : δ ⊢ ρ)
  (hEval : t / ρ ⟶ t' / ρ') :
    ∃ δ', Extends δ' δ ∧ (<{ ∅ / δ' ⊢ t' ⦂ τ }>) ∧ (δ' ⊢ ρ') := by

      generalize heq : (∅ : Context) = Γ at hTy
      induction hTy generalizing t' with (
        subst_vars <;>
        -- discharge the goals where `t` doesn't step
-- `t`가 한 단계 진행하지 않는 경우의 목표를 해결한다.
        inversion hEval <;>
        -- handle the congruence cases where the store typing grows,
        -- but in an uninteresting way
-- 저장소 타이핑이 단순하게 확장되는 합동 규칙의 경우를 처리한다.
        (try
          -- same trick as in the progress proof above, to get
          -- around our unnamed `ih`
-- 위의 진행성 증명과 같은 방법으로 이름 없는 `ih`를 사용한다.
          obtain ⟨δ', hExt, hTy', hStoreTy'⟩ :
              ∃ δ', Extends δ' δ ∧ _ ∧ (δ' ⊢ ρ') := by
            solve_by_elim
          exists δ'; constructor
          assumption; constructor
          constructor <;>
            solve_by_elim [store_weakening] using StlcRefTyping
          assumption) <;>
        -- handle the cases where the store doesn't grow
-- 저장소가 커지지 않는 경우를 처리한다.
        (try
          exists δ; constructor
          apply extends_refl; constructor
          solve_by_elim using StlcRefTyping
          assumption))
    | app h₁ h₂ ih₁ ih₂ =>
      inversion h₁
      exists δ; constructor
      apply extends_refl; constructor
      apply_rules [substitution_preserves_typing] using StlcRefTyping
      assumption
    | @ref_ _ _ τ₁ =>
      exists δ.concat τ₁; constructor
      · rw [List.concat_eq_append]; apply extends_app
      · constructor
        · have h : <{Ref τ₁}> = <{Ref ~((δ.concat τ₁)[ρ.length])}> := by
            simp_all [StoreWellTyped, MyGetElem.getElem]
          rw [h]
          constructor
          simp [StoreWellTyped] at hStoreTy ⊢; lia
        · apply store_well_typed_app <;> assumption
    | deref h =>
      inversion h
      exists δ; constructor
      apply extends_refl; constructor
      have ⟨_, h₂⟩ := hStoreTy; apply h₂; assumption
      assumption
    | assign h₁ =>
      inversion h₁
      exists δ; constructor
      apply extends_refl; constructor
      constructor
      apply assign_pres_store_typing <;> assumption

--  This shorter proof only handles the interesting cases (`app`, `deref`,
--  `assign`, and `ref`) manually, and solves all the mechanical ones
--  automatically.
-- 짧아진 증명에서는 중요한 네 경우(`app`, `deref`, `assign`, `ref`)만 직접 처리하고 기계적인
-- 경우는 모두 자동으로 해결한다.

--  ### Exercise (3 stars): preservation_informal (Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): preservation_informal (수동 채점) ⭐⭐⭐

--  Write a careful informal proof of the preservation theorem,
--  concentrating on the `app`, `deref`, `assign`, and `ref` cases.
-- `app`, `deref`, `assign`, `ref` 경우를 중심으로 보존 정리의 비형식적 증명을 꼼꼼하게 작성하라.

--  ## References and Nontermination
-- ## 참조와 비종료

--  An important fact about the STLC is that it is *normalizing* — that is,
--  every well-typed term can be reduced to a value in a finite number of
--  steps.
-- STLC의 중요한 성질 가운데 하나는 *정규화*다. 즉 타입이 올바른 모든 항을 유한 번 축약해서 값에
-- 도달할 수 있다.
--
--  What about STLC + references? Surprisingly, adding references causes us
--  to lose the normalization property: there exist well-typed terms in the
--  STLC + references which can continue to reduce forever, without ever
--  reaching a normal form!
-- 참조를 갖춘 STLC에서는 어떨까? 놀랍게도 참조를 추가하면 정규화 성질을 잃는다. 타입이 올바른데도
-- 정규형에 도달하지 않고 영원히 축약되는 항이 존재한다!
--
--  How can we construct such a term? The main idea is to make a function
--  which calls itself. We first make a function which calls another
--  function stored in a reference cell; the trick is that we then smuggle
--  in a reference to itself!
-- 그런 항을 어떻게 구성할까? 자기 자신을 호출하는 함수를 만들면 된다. 먼저 참조 셀에 저장한 다른
-- 함수를 호출하는 함수를 만든다. 그런 다음 그 셀을 통해 자기 자신을 가리키게 하는 것이 묘수다.
--
--      (λR : Ref (Unit → Unit).
--          R := (λX:Unit. (!R) unit); (!R) unit)
--      (ref (λX:Unit. unit))
--
--  First, `ref (λX:Unit.unit)` creates a reference to a cell of type
--  `Unit → Unit`. We then pass this reference as the argument to a
--  function which binds it to the name `R`, and assigns to it the function
--  `λX:Unit.(!R) unit` — that is, the function which ignores its argument
--  and calls the function stored in `R` on the argument `unit`; but of
--  course, that function is itself! To start the divergent loop, we
--  execute the function stored in the cell by evaluating `(!r) unit`.
-- 먼저 `ref (λX:Unit.unit)`은 `Unit → Unit` 타입의 값을 담은 셀에 대한 참조를 만든다. 그 참조를
-- 함수에 인자로 넘겨 `R`이라는 이름에 묶고, 셀에 함수 `λX:Unit.(!R) unit`을 대입한다. 이 함수는
-- 인자를 무시하고 `R`에 저장된 함수에 `unit`을 인자로 넘겨 호출한다. 그런데 그 함수는 바로 자기
-- 자신이다! `(!r) unit`을 평가해 셀에 저장된 함수를 실행하면 끝없이 반복된다.
--
--  Here is the divergent term in Lean:
-- 발산하는 항을 Lean으로 쓰면 다음과 같다.

namespace RefsAndNontermination

def loop_fun := <{ λX : Unit. (!R) unit }>

def loop :=
  <{ (λR : Ref (Unit → Unit). (( R := (λX : Unit. (!R) unit) );  ( (! R) unit ) ))
     (ref (λX : Unit. unit)) }>

--  This term is well typed:
-- 이 항은 타입이 올바르다.

theorem loop_typeable : ∃ τ, <{ ∅ / [] ⊢ loop ⦂ τ }> := by
  apply Exists.intro
  apply_rules using StlcRefTyping

--  To show formally that the term diverges, we first define the
--  `step_closure` of the single-step reduction relation, written `⟶+`.
--  This is just like the reflexive step closure of single-step reduction
--  (which we're been writing `⟶*`), except that it is not reflexive:
--  `t ⟶+ t'` means that `τ` can reach `t'` by *one or more* steps of
--  reduction.
-- 항이 발산함을 형식적으로 보이기 위해 우선 한 단계 축약 관계의 `step_closure`를 정의하고 `⟶+`라고
-- 쓴다. 이는 지금까지 `⟶*`라고 쓴 반사적 단계 폐포와 비슷하지만 반사성을 요구하지 않는다.
-- `t ⟶+ t'`는 `τ`가 *한 번 이상* 축약되어 `t'`에 도달한다는 뜻이다.

inductive StepClosure {X:Type} (R: Relation X) : X → X → Prop :=
  | one {x y : X} (h₁ : R x y) : StepClosure R x y
  | step {x y z : X} (h₁ : R x y) (h₂ : StepClosure R y z) : StepClosure R x z

scoped notation:40
  t:71 " / " ρ:41 " ⟶+ " t':71 " / " ρ':41 =>
  StepClosure Step (t, ρ) (t', ρ')

--  Now, we can show that the expression `loop` reduces to the expression
--  `!(loc 0) unit` and the size-one store `[R:=(loc 0)] loop_fun`.
-- 이제 식 `loop`가 축약되면 식 `!(loc 0) unit`과 크기가 1인 저장소 `[R:=(loc 0)] loop_fun`을
-- 얻음을 보일 수 있다.
--
--  As a convenience, we introduce a slight variant of the `normalize`
--  tactic, called `reduce`, which tries solving the goal with `Multi.refl`
--  at each step, instead of waiting until the goal can't be reduced any
--  more. Of course, the whole point is that `loop` doesn't normalize, so
--  the old `normalize` tactic would just go into an infinite loop reducing
--  it forever!
-- 편의를 위해 `normalize` 전술을 약간 바꾼 `reduce`를 도입한다. 이 전술은 목표를 더 이상 축약할 수
-- 없을 때까지 기다리지 않고 매 단계에서 `Multi.refl`로 목표를 해결해 본다. 여기서 `loop`는
-- 정규화되지 않으므로 기존의 `normalize`는 계속 축약하다가 무한 루프에 빠질 것이다.

syntax "reduce" " using " ident,+ : tactic

macro_rules
  | `(tactic| reduce using $xs,*) =>
    `(tactic|
      repeat
        (apply Multi.step
         · solve_by_elim (maxDepth := 15) (constructor := false) [Nat.le.refl, Nat.le.step] using $xs,*
         try apply Multi.refl))

--  Next, we use `reduce` to show that `loop` steps to `!(loc 0) unit`,
--  starting from the ∅ store.
-- 다음으로 `reduce`를 사용해 빈 저장소 ∅에서 시작한 `loop`가 `!(loc 0) unit`으로 축약됨을 보인다.

theorem loop_steps_to_loop_fun :
  loop / [] ⟶*  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] := by
    reduce using StlcRefEval

--  Finally, we show that the latter expression reduces in two steps to
--  itself!
-- 마지막으로 이 식을 두 단계 축약하면 자기 자신이 된다는 것을 보인다!

theorem loop_fun_step_self :
  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] ⟶+
  <{ (! (loc 0)) unit }> / [<{ [R := loc 0] loop_fun }>] := by
    apply StepClosure.step; solve_by_elim using StlcRefEval
    apply StepClosure.one; solve_by_elim using StlcRefEval

--  ### Exercise (4 stars): factorial_ref ⭐⭐⭐⭐
-- ### 연습문제(별 4개): factorial_ref ⭐⭐⭐⭐

--  Use the above ideas to implement a factorial function in STLC with
--  references. (There is no need to prove formally that it really behaves
--  like the factorial. Just finish the example below to make sure it gives
--  the correct result when applied to the argument `4`.)
-- 위의 아이디어를 사용해 참조가 있는 STLC에서 팩토리얼 함수를 구현하라. (실제로 팩토리얼을
-- 계산한다는 사실을 형식적으로 증명할 필요는 없다. 아래 예제를 완성해 인자 `4`를 주었을 때 결과가
-- 올바른지만 확인하라.)

def factorial : Tm :=
  sorry

theorem factorial_type : <{ ∅ / [] ⊢ factorial ⦂ (Nat → Nat) }> := by
  sorry

--  If your definition is correct, you should be able to finish the example
--  below; the proof should be fully automatic using the `reduce` tactic,
--  once the witness is supplied.
-- 정의가 올바르면 아래 예제를 완성할 수 있다. 증인을 제시하면 `reduce` 전술로 나머지 증명이 모두
-- 자동으로 해결되어야 한다.

theorem factorial_4 : ∃ (ρ : Store), <{ factorial 4 }> / [] ⟶* .const 24 / ρ := by
  sorry

--  (End of exercise)
-- (연습문제 끝)

end RefsAndNontermination

--  ## References and Subtyping
-- ## 참조와 서브타이핑

--  How do references fit in a type system with Subtyping, as is commonly
--  used in object-oriented languages?
-- 객체 지향 언어에서 흔히 쓰는 서브타이핑을 갖춘 타입 시스템에서는 참조를 어떻게 다룰까?

--  ### Recalling Subtyping
-- ### 서브타이핑 복습

--  Recall the grammar of types `τ`, so far built from `Nat`, `Unit`, arrow
--  types, and reference types. We extend it with one more base type, `⊤`,
--  the maximum element of the subtype relation:
-- 지금까지 타입 `τ`의 문법에는 `Nat`, `Unit`, 화살표 타입, 참조 타입이 있었다. 여기에 서브타입
-- 관계의 최대 원소인 기본 타입 `⊤`를 추가한다.

--  τ ::= ...    (other forms unchanged)
--      | ⊤

--  Recall (from Subtyping) the subsumption rule, which lets a term be used
--  at a supertype of its derived type:
-- Subtyping 장의 포섭 규칙을 떠올려 보자. 이 규칙에 따르면 항을 그 항에 대해 유도한 타입의 상위
-- 타입으로도 사용할 수 있다.
--
--      Γ ⊢ t₁ ⦂ τ₁
--       τ₁ <: τ₂
--      -----------  (sub)
--      Γ ⊢ t₁ ⦂ τ₂
--
--  Also recall the subtyping rules for these types `τ`: reflexivity and
--  transitivity, the rule for `⊤`, and the rule for arrow types, which is
--  contravariant in the argument type and covariant in the result type.
-- 이들 타입 `τ`에 대한 서브타이핑 규칙도 떠올려 보자. 반사성과 추이성, `⊤`에 대한 규칙, 그리고
-- 인자 타입에는 반변이고 결과 타입에는 공변인 화살표 타입 규칙이 있다.
--
--            σ <: υ
--            υ <: τ
--            ------        (trans)
--            σ <: τ
--
--            ------        (refl)
--            τ <: τ
--
--            ------        (⊤)
--            σ <: ⊤
--
--           τ₁ <: σ₁
--           σ₂ <: τ₂
--      ------------------  (arrow)
--      σ₁ → σ₂ <: τ₁ → τ₂

--  ### Subtyping Reference Types
-- ### 참조 타입의 서브타이핑

--  What should the subtyping rule for `Ref τ` be? A good guess is to treat
--  `Ref` covariantly.
-- `Ref τ`의 서브타이핑 규칙은 어때야 할까? 먼저 `Ref`를 공변으로 다루는 방법을 생각할 수 있다.
--
--          τ <: τ'
--      ---------------  (ref_co_wrong)
--      Ref τ <: Ref τ'
--
--  That is, one reference type is a subtype of another if the types of
--  their contents are subtypes. Intuitive as it seems, this rule unsound.
--  To see why, consider the following function, which has type
--  `Ref ⊤ → ⊤ → Unit`.
-- 즉 내용의 타입 사이에 서브타입 관계가 있으면 참조 타입 사이에도 같은 관계가 있다는 규칙이다.
-- 직관적으로 보이지만 건전하지 않다. 이유를 알아보려면 타입이 `Ref ⊤ → ⊤ → Unit`인 다음 함수를
-- 보자.
--
--      λx:Ref ⊤. λy:⊤. x := y
--
--  Now consider a program that uses the function:
-- 이 함수를 사용하는 프로그램을 생각해 보자.
--
--      let f:Ref ⊤ → ⊤ → Unit = λx:Ref ⊤. λy:⊤. x := y in
--      let x:Ref (Unit → Unit) = ref (λx:Unit. x) in
--      f x 1
--
--  This program typechecks. The term `ref (λx:Unit. x)` has type
--  `Ref (Unit → Unit)`, and rule `ref_co_wrong` lets us treat that as a
--  subtype of `Ref ⊤`, so the call `f x` is well typed. While the program
--  evaluates safely (producing a unit value), it seems fishy: we
--  initialized the reference with a function, but then assigned to it a
--  number. Could this go wrong? Yes, it can, as we can see by extending
--  the program:
-- 이 프로그램은 타입 검사를 통과한다. `ref (λx:Unit. x)`의 타입은 `Ref (Unit → Unit)`이고,
-- `ref_co_wrong` 규칙에 따라 이를 `Ref ⊤`의 서브타입으로 취급할 수 있으므로 `f x` 호출의 타입이
-- 올바르다. 프로그램은 안전하게 유닛 값을 내지만, 함수로 초기화한 참조에 수를 대입한다는 점이
-- 수상하다. 실제로 문제가 생길 수 있을까? 프로그램을 조금 확장해 보면 그렇다는 것을 알 수 있다.
--
--      let f:Ref ⊤ → ⊤ → Unit = λx:Ref ⊤. λy:⊤. x := y in
--      let x:Ref (Unit → Unit) = ref (λx:Unit. x) in
--      f x 1;
--      !x ()
--
--  This program also typechecks: variable `x` has type
--  `Ref (Unit →
--  Unit)`, so `!x` is a function that takes a `Unit`, and
--  thus `!x ()` typechecks, and the whole program has type `Unit`. But the
--  program will get stuck when evaluated, because the value in the
--  location pointed to by `x` is the number `1`, not a function, as a
--  result of the assignment on the line above!
-- 이 프로그램도 타입 검사를 통과한다. 변수 `x`의 타입이 `Ref (Unit → Unit)`이므로 `!x`는 `Unit`을
-- 받는 함수다. 따라서 `!x ()`의 타입도 올바르고 프로그램 전체의 타입은 `Unit`이다. 하지만 평가하면
-- 막힌다. 바로 앞줄의 대입 때문에 `x`가 가리키는 위치에 함수 대신 수 `1`이 들어 있기 때문이다!
--
--  What happened?
-- 무엇이 잘못되었을까?
--
--  A good way to think about it is that the rule `(ref_co_wrong)` is only
--  sound in contexts in which the location is *read*. It is safe to
--  dereference a location of type `Ref Nat` in a context expecting a
--  `Ref ⊤`, because dereferencing the storage produces a `Nat`, which (by
--  subtyping) can be used wherever a `⊤` is needed. What happened in our
--  example is that we applied this rule in a context where the location is
--  *written*. The assignment can violate the assumptions made about the
--  type of the same location at other places in the typing derivation: one
--  point in the derivation treats the location's type as
--  `Ref Nat <: Ref ⊤` (the call to `f x 1`), but another treats it as
--  `Ref (Nat → Nat) <: Ref ⊤`. The problem is that `f` acts on its
--  assumption and writes the contents of the location, which then breaks
--  the assumption made at the other program point.
-- `(ref_co_wrong)` 규칙은 위치를 *읽는* 문맥에서만 건전하다고 생각하면 이해하기 쉽다. `Ref ⊤`를
-- 기대하는 곳에서 타입이 `Ref Nat`인 위치를 역참조하는 것은 안전하다. 역참조 결과인 `Nat`은
-- 서브타이핑에 따라 `⊤`가 필요한 어디서나 쓸 수 있기 때문이다. 그런데 예제에서는 위치에 *쓰는*
-- 문맥에서 이 규칙을 적용했다. 이렇게 대입하면 타이핑 유도의 다른 곳에서 같은 위치의 타입에 대해
-- 세운 가정이 깨질 수 있다. 유도의 한 지점(`f x 1` 호출)에서는 위치의 타입을 `Ref Nat <: Ref ⊤`로
-- 취급하고, 다른 지점에서는 `Ref (Nat → Nat) <: Ref ⊤`로 취급한다. `f`가 자신의 가정에 따라 그
-- 위치에 값을 쓰는 순간 다른 지점의 가정이 깨진다.
--
--  The solution is to change the subtyping rule for references to be
--  *invariant*:
-- 이 문제를 해결하려면 참조 타입에 *무공변성*을 적용하도록 서브타이핑 규칙을 바꾼다.
--
--          τ₁ = τ₂
--      ----------------  (ref)
--      Ref τ₁ <: Ref τ₂

--  ### Read-Only References
-- ### 읽기 전용 참조

--  The invariant rule prevents our problematic program, but prevents some
--  safe programs like `(λx:Ref ⊤. !x) (ref 1)`, because `Ref Nat` is not a
--  subtype of `Ref ⊤`. We can recover some of the lost expressiveness by
--  introducing another type for *read-only* references, which we write
--  `RefRO τ`.
-- 이 규칙은 앞에서 문제가 된 프로그램을 걸러 내지만, `(λx:Ref ⊤. !x) (ref 1)`처럼 안전한
-- 프로그램도 받아들이지 않는다. `Ref Nat`이 `Ref ⊤`의 서브타입이 아니기 때문이다. 이때 `RefRO τ`라는
-- *읽기 전용* 참조 타입을 따로 도입하면 안전한 프로그램 중 일부를 다시 표현할 수 있다.
--
--  This may seem like a strange solution: Why would we want a reference we
--  can't write through, when the whole point of references is mutation?
--  The reason is that we get subtyping (covariant) polymorphism for code
--  that only ever reads references, while still allowing references to be
--  written to in other contexts. This is the same idea behind giving a
--  function parameter the type `const T*` in C, or the type `&T` in Rust:
--  the callee's view of the data is restricted to reading, but the caller
--  retains the object's full capabilities (when the call returns).
-- 참조의 목적은 값을 바꾸는 것인데 쓸 수 없는 참조를 왜 만들까? 참조를 읽기만 하는 코드에서는 공변
-- 서브타이핑에 따른 다형성을 활용하면서, 다른 문맥에서는 여전히 같은 참조에 쓸 수 있기 때문이다.
-- C에서 함수 매개변수에 `const T*` 타입을 주거나 Rust에서 `&T` 타입을 주는 것과 같은 생각이다.
-- 호출된 함수에서는 데이터를 읽을 수만 있지만 호출이 끝나면 호출자는 객체를 다시 온전히 사용할 수
-- 있다.
--
--  Supporting read-only references takes three changes to the system.
-- 읽기 전용 참조를 지원하려면 세 군데를 바꿔야 한다.
--
--  First, change the typing rule for `!t` to require `t` to have type
--  `RefRO τ` instead of `Ref τ`. The other reference typing rules are
--  unchanged.
-- 첫째, `!t`의 타이핑 규칙을 바꿔 `t`의 타입으로 `Ref τ` 대신 `RefRO τ`를 요구한다. 다른 참조
-- 타이핑 규칙은 그대로 둔다.
--
--      Γ ⊢ t₁ ⦂ RefRO τ₁
--      -----------------  (derefRO)
--      Γ ⊢ !t₁ ⦂ τ₁
--
--  Second, add a subtyping rule that says every reference is also a
--  read-only reference.
-- 둘째, 모든 참조가 읽기 전용 참조이기도 하다는 서브타이핑 규칙을 추가한다.
--
--      ----------------  (refRO_of_ref)
--      Ref τ <: RefRO τ
--
--  Third, add a subtyping rule making `RefRO` covariant, since a read-only
--  reference is only ever read from.
-- 셋째, 읽기 전용 참조는 읽을 때만 쓰므로 `RefRO`를 공변으로 만드는 서브타이핑 규칙을 추가한다.
--
--            τ₁ <: τ₂
--      --------------------  (refRO)
--      RefRO τ₁ <: RefRO τ₂
--
--  Now, our safe program typechecks: we read through a `RefRO ⊤` instead
--  of a `Ref ⊤`:
-- 이제 앞서 본 안전한 프로그램이 타입 검사를 통과한다. `Ref ⊤` 대신 `RefRO ⊤`를 통해 읽기
-- 때문이다.
--
--      -- (λx:Ref ⊤. !x) (ref 1) TYPE INCORRECT
--      (λx:RefRO ⊤. !x) (ref 1) -- Ok!
--
--  The argument `ref 1` has type `Ref Nat`; rule `refRO_of_ref` gives
--  `Ref
--  Nat <: RefRO Nat`, and rule `refRO` together with transitivity
--  gives `RefRO Nat <: RefRO ⊤`, so the application typechecks by
--  subsumption. The body `!x` then typechecks by the new `derefRO` rule.
-- 인자 `ref 1`의 타입은 `Ref Nat`이다. `refRO_of_ref`에서 `Ref Nat <: RefRO Nat`을 얻고 `refRO`와
-- 추이성을 사용해 `RefRO Nat <: RefRO ⊤`를 얻으므로 포섭을 통해 함수 적용이 타입 검사를 통과한다.
-- 본문 `!x`의 타입은 새 `derefRO` 규칙으로 확인한다.
--
--  Here is a more realistic illustration of the idiom described above,
--  reusing the `Person`/`Student` records from Subtyping, where
--  `Student <: Person`:
-- 더 현실적인 예로 앞서 설명한 방식을 살펴보자. Subtyping 장의 `Person`과 `Student` 레코드를 다시
-- 사용하며 `Student <: Person`이 성립한다.
--
--      let bob: Ref Student = ... in
--      let age: RefRO Person → Nat = λp:RefRO Person. (!p).age in
--      let x:Nat = age bob in
--      bob.gpa := 2
--
--  The application `age bob` typechecks because we can prove that
--  `bob : RefRO Person`, as required by the application, by subsumption:
--  Subtyping rule `refRO_of_ref` gives `Ref Student <: RefRO Student`, and
--  since `Student <: Person`, rule `refRO` gives
--  `RefRO Student <: RefRO Person`; by transitivity,
--  `Ref Student <: RefRO Person`. Crucially, this application does not
--  affect the typing of `bob` after the call; it still has type
--  `Ref Student`, so we can assign to `gpa` from `bob`, which we could not
--  do if it had type `RefRO Person` rather than type `Ref Student`.
-- `age bob`이 타입 검사를 통과하는 이유는 이 적용에 필요한 `bob : RefRO Person`을 포섭으로 보일 수
-- 있기 때문이다. 서브타이핑 규칙 `refRO_of_ref`를 쓰면 `Ref Student <: RefRO Student`이고,
-- `Student <: Person`이므로 `refRO`에 따라 `RefRO Student <: RefRO Person`이다. 추이성으로
-- `Ref Student <: RefRO Person`을 얻는다. 중요한 점은 적용 이후 `bob`의 타입이 그대로라는 것이다.
-- 여전히 `Ref Student`이므로 `bob`의 `gpa`에 대입할 수 있다. 타입이 `RefRO Person`이었다면
-- 불가능했을 일이다.

--  ### Exercise (2 stars): refro_soundness_informal (Optional, Manually graded) ⭐⭐
-- ### 연습문제(별 2개): refro_soundness_informal (선택, 수동 채점) ⭐⭐

--  Give an informal argument for why the extension with `RefRO` is sound.
--  What invariant on the store typing is needed for `Progress`, and must
--  be preserved by `Preservation`?
-- `RefRO`를 추가한 확장이 왜 건전한지 비형식적으로 논증하라. `Progress`에 필요하고 `Preservation`이
-- 보존해야 할 저장소 타이핑의 불변식은 무엇인가?

--  ### Exercise (3 stars): refwo_design (Optional, Manually graded) ⭐⭐⭐
-- ### 연습문제(별 3개): refwo_design (선택, 수동 채점) ⭐⭐⭐

--  Suppose we added a dual, *write-only* reference type, `RefWO τ`, which
--  permits assignment but not dereference.
-- 쌍대 개념으로, 대입은 허용하되 역참조는 허용하지 않는 *쓰기 전용* 참조 타입 `RefWO τ`를
-- 추가한다고 하자.
--  1. What should be the subtyping rule for `RefWO` itself?
-- 1. `RefWO` 자체의 서브타이핑 규칙은 어떻게 써야 하는가?
--  2. What should be the subtyping rule relating `Ref` and `RefWO`, and
--     how does the typing rule for assignment need to change?
-- 2. `Ref`와 `RefWO`의 관계를 나타내는 서브타이핑 규칙은 무엇이고 대입의 타이핑 규칙은 어떻게
-- 바꿔야 하는가?
--  3. Give an example program that typechecks using these new rules but
--     would not typecheck without them.
-- 3. 새 규칙을 사용하면 타입 검사를 통과하지만 이 규칙들 없이는 통과하지 못하는 프로그램을 하나
-- 제시하라.
--  4. Give an informal argument for why these new rules are sound.
-- 4. 새 규칙들이 왜 건전한지 비형식적으로 논증하라.

--  ### A Bit of History
-- ### 역사적 배경

--  The challenge of subtyping mutable locations has an interesting
--  history. Early versions of the object-oriented programming language
--  Eiffel had the incorrect, covariant subtyping rule for references
--  (among other subtyping errors; see Cook (1989)).
-- 가변 위치의 서브타이핑 문제에는 흥미로운 역사가 있다. 객체 지향 언어 Eiffel의 초기 버전에는
-- 참조에 대해 잘못된 공변 서브타이핑 규칙이 있었다. 다른 서브타이핑 오류도 있었는데, Cook(1989)을
-- 참고하라.
--
--  The Java programming language employs the unsound rule as applied to
--  arrays of reference type:
-- Java는 참조 타입의 배열에 다음과 같이 이 건전하지 않은 규칙을 적용한다.
--
--            τ₁ <: τ₂
--      --------------------  (array)
--      Array τ₁ <: Array τ₂
--
--  It addresses the unsoundness by inserting a dynamic check: the declared
--  type of the contents of an array is included in its run-time
--  representation, and any attempted run-time assignment to the array that
--  is not a subtype of this type (as would be the case in our problematic
--  example above) is rejected, resulting in a thrown exception. This
--  approach makes the type system simpler, but at the cost of run-time
--  overhead and the need to handle failures.
-- Java는 동적 검사로 배열의 타입 건전성 문제를 해결한다. 배열의 런타임 표현에는 원소의 선언 타입이
-- 들어 있다. 앞의 예처럼 대입하려는 값의 런타임 타입이 이 선언 타입의 서브타입이 아니면 예외를
-- 던진다. 덕분에 타입 시스템이 단순해지지만, 실행 중에 타입을 검사하는 비용이 들고 검사 실패도
-- 처리해야 한다.

--  ## Additional Exercises
-- ## 추가 연습문제

--  ### Exercise (5 stars): garbage_collector (Optional) ⭐⭐⭐⭐⭐
-- ### 연습문제(별 5개): garbage_collector (선택) ⭐⭐⭐⭐⭐

--  Challenge problem: modify our formalization to include an account of
--  garbage collection, and prove that it satisfies whatever nice
--  properties you can think to prove about it.
-- 도전 문제. 가비지 컬렉션을 다루도록 이 장의 형식화를 수정하고, 가비지 컬렉션에 관해 떠올릴 수
-- 있는 바람직한 성질을 증명하라.

--  (End of exercise)
-- (연습문제 끝)

end STLCRef

-- Source revision: 57ee1a8, committed 2026-12-03 15:09 UTC
-- 원본 리비전: 57ee1a8, 커밋 시각: 2026-12-03 15:09 UTC

namespace STLCRef

def store_lookup (n : Nat) (st : Store) : Tm := st.getD n .unit
def store_Tlookup (n : Nat) (st : StoreTy) : Ty := st.getD n .unit

def replace (n : Nat) (x : α) (xs : List α) : List α := xs.set n x

theorem replace_nil (n : Nat) (x : α) : replace n x [] = [] := by
  cases n <;> rfl

theorem length_replace (n : Nat) (x : α) (xs : List α) :
    (replace n x xs).length = xs.length := by simp [replace]

theorem nth_eq_last (xs : List α) (x defaultValue : α) :
    (xs ++ [x]).getD xs.length defaultValue = x := by
  induction xs with
  | nil => rfl
  | cons _ xs ih => exact ih

-- In the original both attempts are aborted. These propositions let the reader
-- compare the missing hypotheses with the final preservation theorem.
-- 원문에서는 두 시도 모두 증명을 중단한다. 이 명제들을 최종 보존 정리와 비교하면 어느 가정이
-- 빠졌는지 볼 수 있다.
def preservation_wrong : Prop :=
  ∀ δ a t st u st', HasType δ ∅ t a → Step (t,st) (u,st') → HasType δ ∅ u a

def preservation_lesswrong : Prop :=
  ∀ δ a t st u st', HasType δ ∅ t a → Step (t,st) (u,st') →
    StoreWellTyped δ st → HasType δ ∅ u a

end STLCRef

-- Rocq 원문 (References.v)
-- (** * References: Typing Mutable References *)
-- * References: 가변 참조의 타입
-- 
-- (** Up to this point, we have considered a variety of _pure_
--     language features, including functional abstraction, basic types
--     such as numbers and booleans, and structured types such as records
--     and variants.  These features form the backbone of most
--     programming languages -- including purely functional languages
--     such as Haskell and "mostly functional" languages such as ML, as
--     well as imperative languages such as C and object-oriented
--     languages such as Java, C[#], and Scala.
-- 지금까지 함수 추상화, 수와 불리언 같은 기본 타입, 레코드와 변형 타입 같은 구조화된 타입을 비롯해
-- 여러 _순수한_ 언어 기능을 살펴보았다. 이 기능들은 Haskell 같은 순수 함수형 언어와 ML 같은
-- ‘대체로 함수형인’ 언어부터 C 같은 명령형 언어와 Java, C[#], Scala 같은 객체 지향 언어까지
-- 대부분의 프로그래밍 언어에서 뼈대를 이룬다.
-- 
--     Most practical languages also include various _impure_
--     features that cannot be described in the simple semantic framework
--     we have used so far.  In particular, besides just yielding
--     results, computation in these languages may assign to mutable
--     variables (reference cells, arrays, mutable record fields, etc.);
--     perform input and output to files, displays, or network
--     connections; make non-local transfers of control via exceptions,
--     jumps, or continuations; engage in inter-process synchronization
--     and communication; and so on.  In the literature on programming
--     languages, such "side effects" of computation are collectively
--     referred to as _computational effects_.
-- 실용 언어 대부분에는 지금까지 사용한 단순한 의미론으로 설명하기 어려운 _비순수_ 기능도 있다.
-- 계산은 결과를 내는 것 외에도 가변 변수(참조 셀, 배열, 가변 레코드 필드 등)에 값을 대입하거나,
-- 파일이나 화면, 네트워크 연결을 통해 입출력을 수행할 수 있다. 예외, 점프, 계속(continuation)을
-- 통해 멀리 떨어진 곳으로 제어를 넘기기도 하고, 프로세스끼리 동기화하거나 통신하기도 한다.
-- 프로그래밍 언어 문헌에서는 계산의 이런 ‘부수 효과’를 통틀어 _계산 효과_라고 한다.
-- 
--     In this chapter, we'll see how one sort of computational effect --
--     mutable references -- can be added to the calculi we have studied.
--     The main extension will be dealing explicitly with a _store_ (or
--     _heap_) and _pointers_ that name store locations.  This extension
--     is fairly straightforward to define; the most interesting part is
--     the refinement we need to make to the statement of the type
--     preservation theorem. *)
-- 이 장에서는 앞서 살펴본 계산 체계에 계산 효과의 한 종류인 가변 참조를 추가한다. 이를 위해
-- _저장소_(또는 _힙_)와 저장 위치를 가리키는 _포인터_를 명시적으로 다룬다. 확장 자체를 정의하기는
-- 비교적 쉽다. 흥미로운 부분은 타입 보존 정리의 명제를 어떻게 다듬어야 하는가다.
-- 
-- Set Warnings "-notation-overridden,-parsing,-deprecated-hint-without-locality".
-- Set Warnings "-deprecated-syntactic-definition".
-- From Stdlib Require Import Strings.String.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import PeanoNat.
-- From Stdlib Require Import Lia.
-- From PLF Require Import Maps.
-- From PLF Require Import Smallstep.
-- From Stdlib Require Import List. Import Datatypes.
-- Check length.
-- 
-- Import Nat.
-- 
-- (* ################################################################# *)
-- (** * Definitions *)
-- * 정의
-- 
-- (** Pretty much every programming language provides some form of
--     assignment operation that changes the contents of a previously
--     allocated piece of storage.  (Rocq's internal language Gallina is a
--     rare exception!)
-- 거의 모든 프로그래밍 언어는 이미 할당한 저장 공간의 내용을 바꾸는 대입 연산을 제공한다. (Rocq의
-- 내부 언어 Gallina는 드문 예외다!)
-- 
--     In some languages -- notably ML and its relatives -- the
--     mechanisms for name binding and those for assignment are kept
--     separate.  We can have a variable [x] whose _value_ is the number
--     [5], or we can have a variable [y] whose value is a
--     _reference_ (or _pointer_) to a mutable cell whose current
--     contents is [5].  These are different things, and the difference
--     is visible to the programmer.  We can add [x] to another number,
--     but not assign to it.  We can use [y] to assign a new value to the
--     cell that it points to (by writing [y:=84]), but we cannot use [y]
--     directly as an argument to an operation like [+].  Instead, we
--     must explicitly _dereference_ it, writing [!y] to obtain its
--     current contents.
-- ML과 그 계열 언어에서는 이름을 값에 묶는 일과 값을 대입하는 일을 구분한다. 변수 [x]의 _값_이 수
-- [5]일 수도 있고, 변수 [y]의 값이 현재 [5]를 담은 가변 셀에 대한 _참조_(또는 _포인터_)일 수도
-- 있다. 프로그래머는 둘을 다르게 다룬다. [x]를 다른 수에 더할 수는 있지만 그 자리에 새 값을 대입할
-- 수는 없다. [y:=84]처럼 쓰면 [y]가 가리키는 셀에 새 값을 대입할 수 있다. 반면 [+] 같은 연산의
-- 인자로는 [y]를 바로 넘길 수 없다. 현재 내용을 얻으려면 [!y]라고 써서 명시적으로 _역참조_해야
-- 한다.
-- 
--     In most other languages -- in particular, in all members of the C
--     family, including Java -- _every_ variable name refers to a
--     mutable cell, and the operation of dereferencing a variable to
--     obtain its current contents is implicit.
-- 이와 달리 다른 언어 대부분에서는, 특히 Java를 비롯한 모든 C 계열 언어에서는 _모든_ 변수 이름이
-- 가변 셀을 가리킨다. 변수에서 현재 내용을 읽을 때 역참조는 암묵적으로 일어난다.
-- 
--     For purposes of formal study, it is useful to keep these
--     mechanisms separate.  The development in this chapter will closely
--     follow ML's model.  Applying the lessons learned here to C-like
--     languages is a straightforward matter of collapsing some
--     distinctions and rendering some operations such as dereferencing
--     implicit instead of explicit. *)
-- 형식적으로 연구할 때는 두 연산을 구분하는 편이 편리하다. 이 장에서는 ML의 모델을 충실히 따른다.
-- 여기서 배운 결과를 C 계열 언어에 적용하기는 쉽다. 몇 가지 구분을 합치고 역참조 같은 연산을
-- 암묵적으로 처리하면 된다.
-- 
-- (* ################################################################# *)
-- (** * Syntax *)
-- * 구문
-- 
-- (** In this chapter, we study adding mutable references to the
--     simply-typed lambda calculus with natural numbers. *)
-- 이 장에서는 자연수를 갖춘 단순 타입 람다 계산에 가변 참조를 추가한다.
-- 
-- Module STLCRef.
-- 
-- (** The basic operations on references are _allocation_,
--     _dereferencing_, and _assignment_.
-- 참조에 대한 기본 연산은 _할당_, _역참조_, _대입_이다.
-- 
--        - To allocate a reference, we use the [ref] operator, providing
--          an initial value for the new cell.
-- - 참조를 할당하려면 [ref] 연산자에 새 셀의 초깃값을 준다.
-- 
--          For example, [ref 5] creates a new cell containing the value
--          [5] and reduces to a reference to that cell.
-- 예를 들어 [ref 5]는 값 [5]를 담은 새 셀을 만들고 그 셀을 가리키는 참조로 축약된다.
-- 
--        - To read the current value of this cell, we use the
--          dereferencing operator [!].
-- - 셀의 현재 값을 읽을 때는 역참조 연산자 [!]를 사용한다.
-- 
--          For example, [!(ref 5)] reduces to [5].
-- 예를 들어 [!(ref 5)]는 [5]로 축약된다.
-- 
--        - To change the value stored in a cell, we use the assignment
--          operator.
-- - 셀에 저장된 값을 바꿀 때는 대입 연산자를 사용한다.
-- 
--          If [r] is a reference, [r := 7] will store the value [7] in
--          the cell referenced by [r]. *)
-- [r]이 참조이면 [r := 7]은 [r]이 가리키는 셀에 값 [7]을 저장한다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Types *)
-- *** 타입
-- 
-- (** We start with the simply typed lambda calculus over the
--     natural numbers. Besides the base natural-number type and arrow
--     types, we add two more types to deal with references. First, we
--     need the _unit type_, which we will use as the result type of an
--     assignment operation.  We then add _reference types_. *)
-- 자연수를 갖춘 단순 타입 람다 계산에서 시작한다. 기본 타입인 자연수 타입과 화살표 타입에 더해
-- 참조를 다룰 타입 두 가지를 추가한다. 먼저 대입 연산의 결과 타입으로 사용할 _유닛 타입_이
-- 필요하다. 여기에 _참조 타입_을 추가한다.
-- 
-- (** If [T] is a type, then [Ref T] is the type of references to
--     cells holding values of type [T].
-- [T]가 타입이면 [Ref T]는 타입이 [T]인 값을 담는 셀에 대한 참조 타입이다.
-- 
--       T ::= Nat
--           | Unit
--           | T -> T
--           | Ref T
-- *)
-- 
-- Inductive ty : Type :=
--   | Ty_Nat   : ty
--   | Ty_Unit  : ty
--   | Ty_Arrow : ty -> ty -> ty
--   | Ty_Ref   : ty -> ty.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Terms *)
-- *** 항
-- 
-- (** Besides the usual variables, abstractions, applications,
--     terms related to natural numbers, and [unit], we need four
--     more sorts of terms to handle mutable references:
-- 기존의 변수, 추상화, 적용, 자연수 관련 항, [unit]에 더해 가변 참조를 다룰 네 종류의 항이
-- 필요하다.
-- 
--       t ::= ...              Terms
--           | ref t              allocation
--           | !t                 dereference
--           | t := t             assignment
--           | l                  location
-- *)
-- 
-- Inductive tm  : Type :=
--   (* STLC with numbers: *)
-- 수를 갖춘 STLC
--   | tm_var    : string -> tm
--   | tm_app    : tm -> tm -> tm
--   | tm_abs    : string -> ty -> tm -> tm
--   | tm_const  : nat -> tm
--   | tm_succ    : tm -> tm
--   | tm_pred    : tm -> tm
--   | tm_mult    : tm -> tm -> tm
--   | tm_if0  : tm -> tm -> tm -> tm
--   (* New terms: *)
-- 새로 추가하는 항
--   | tm_unit   : tm
--   | tm_ref    : tm -> tm
--   | tm_deref  : tm -> tm
--   | tm_assign : tm -> tm -> tm
--   | tm_loc    : nat -> tm.
-- 
-- Declare Custom Entry stlc_ty.
-- Declare Custom Entry stlc_tm.
-- Declare Scope stlc_scope.
-- Notation "x" := x (in custom stlc_ty at level 0, x global) : stlc_scope.
-- 
-- Notation "<{{ x }}>" := x (x custom stlc_ty).
-- 
-- Notation "( t )" := t (in custom stlc_ty at level 0, t custom stlc_ty) : stlc_scope.
-- Notation "S -> T" :=
--   (Ty_Arrow S T) (in custom stlc_ty at level 99, right associativity) : stlc_scope.
-- 
-- Notation "$( t )" := t (in custom stlc_ty at level 0, t constr) : stlc_scope.
-- 
-- Notation "$( x )" := x (in custom stlc_tm at level 0, x constr, only parsing) : stlc_scope.
-- Notation "x" := x (in custom stlc_tm at level 0, x constr at level 0) : stlc_scope.
-- Notation "<{ e }>" := e (e custom stlc_tm at level 200) : stlc_scope.
-- Notation "( x )" := x (in custom stlc_tm at level 0, x custom stlc_tm) : stlc_scope.
-- 
-- Notation "x y" :=
--   (tm_app x y) (in custom stlc_tm at level 10, left associativity)
--   : stlc_scope.
-- Notation "\ x : t , y" :=
--   (tm_abs x t y) (in custom stlc_tm at level 200, x global,
--                      t custom stlc_ty,
--                      y custom stlc_tm at level 200,
--                      left associativity).
-- Coercion tm_var : string >-> tm.
-- Arguments tm_var _%_string.
-- 
-- Notation "'Nat'" := Ty_Nat (in custom stlc_ty at level 0).
-- Notation "'succ' x" := (tm_succ x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "'pred' x" := (tm_pred x) (in custom stlc_tm at level 10,
--                                      x custom stlc_tm at level 0) : stlc_scope.
-- Notation "x * y" := (tm_mult x y) (in custom stlc_tm at level 95,
--                                       right associativity) : stlc_scope.
-- Notation "'if0' x 'then' y 'else' z" :=
--   (tm_if0 x y z) (in custom stlc_tm at level 0,
--                     x custom stlc_tm at level 0,
--                     y custom stlc_tm at level 0,
--                     z custom stlc_tm at level 0) : stlc_scope.
-- 
-- Coercion tm_const : nat >-> tm.
-- 
-- Notation "'Unit'" :=
--   (Ty_Unit) (in custom stlc_ty at level 0) : stlc_scope.
-- Notation "'unit'" := tm_unit (in custom stlc_tm at level 0) : stlc_scope.
-- 
-- Notation "'Ref' t" :=
--   (Ty_Ref t) (in custom stlc_ty at level 4).
-- Notation "'loc' x" := (tm_loc x) (in custom stlc_tm at level 2) : stlc_scope.
-- Notation "'ref' x" := (tm_ref x) (in custom stlc_tm at level 2) : stlc_scope.
-- Notation "'!' x " := (tm_deref x) (in custom stlc_tm at level 2) : stlc_scope.
-- Notation " e1 ':=' e2 " := (tm_assign e1 e2) (in custom stlc_tm at level 21) : stlc_scope.
-- 
-- Open Scope stlc_scope.
-- 
-- (** Intuitively:
-- 각 항의 의미는 다음과 같다.
--     - [ref t] (formally, [ref t]) allocates a new reference cell
--       with the value [t] and reduces to the location of the newly
--       allocated cell;
-- - [ref t](형식 표기로는 [ref t])는 값 [t]를 담은 새 참조 셀을 할당하고 그 셀의 위치로 축약된다.
-- 
--     - [!t] (formally, [deref t]) reduces to the contents of the
--       cell referenced by [t];
-- - [!t](형식 표기로는 [deref t])는 [t]가 가리키는 셀의 내용으로 축약된다.
-- 
--     - [t1 := t2] (formally, [assign t1 t2]) assigns [t2] to the
--       cell referenced by [t1]; and
-- - [t1 := t2](형식 표기로는 [assign t1 t2])는 [t1]이 가리키는 셀에 [t2]를 대입한다.
-- 
--     - [l] (formally, [loc l]) is a reference to the cell at
--       location [l].  We'll discuss locations later. *)
-- - [l](형식 표기로는 [loc l])은 위치 [l]에 있는 셀에 대한 참조다. 위치는 뒤에서 다시 다룬다.
-- 
-- (** In informal examples, we'll also freely use the extensions
--     of the STLC developed in the [MoreStlc] chapter; however, to keep
--     the proofs small, we won't bother formalizing them again here.  (It
--     would be easy to do so, since there are no very interesting
--     interactions between those features and references.) *)
-- 비형식적인 예에서는 [MoreStlc] 장의 STLC 확장 기능도 자유롭게 사용한다. 증명을 짧게 유지하기
-- 위해 여기서 다시 형식화하지는 않는다. (참조와 특별히 복잡하게 상호작용하는 기능은 없으므로 다시
-- 형식화하기는 쉽다.)
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Typing (Preview) *)
-- *** 타이핑 미리 보기
-- 
-- (** Informally, the typing rules for allocation, dereferencing, and
--     assignment look roughly like this:
-- 할당, 역참조, 대입의 타이핑 규칙을 비형식적으로 쓰면 대략 다음과 같다.
-- 
--                            Gamma |-- t1 \in T1
--                        ---------------------------                    (T_Ref)
--                        Gamma |-- ref t1 \in Ref T1
-- 
--                         Gamma |-- t1 \in Ref T1
--                         -----------------------                     (T_Deref)
--                           Gamma |-- !t1 \in T1
-- 
--                         Gamma |-- t1 \in Ref T2
--                           Gamma |-- t2 \in T2
--                        -------------------------                   (T_Assign)
--                        Gamma |-- t1 := t2 : Unit
-- 
--     The rule for locations will require a bit more machinery, and this
--     will motivate some changes to the other rules; we'll come back to
--     this later. *)
-- 위치에 대한 규칙을 세우려면 몇 가지 개념을 더 도입해야 하고, 그에 맞춰 다른 규칙도 수정해야
-- 한다. 이 문제는 뒤에서 다시 살펴본다.
-- 
-- (* ----------------------------------------------------------------- *)
-- (** *** Values and Substitution *)
-- *** 값과 치환
-- 
-- (** Besides abstractions, numbers, and the unit value, we have one new
--     type of value: locations.
-- 추상화, 수, 유닛 값에 더해 위치라는 새 종류의 값이 생긴다.
-- 
--     A location is a concrete pointer value -- think of it like an address
--     in memory. Locations should never be written directly by programmers;
--     they are used to keep track of the intermediate states of programs
--     involving references. In particular, the result of a [ref] expression
--     is a location. *)
-- 위치는 메모리 주소처럼 구체적인 포인터 값이다. 프로그래머가 프로그램에 위치를 직접 쓰는 일은
-- 없다. 위치는 참조를 사용하는 프로그램이 거치는 중간 상태를 나타내는 데 쓰인다. 특히 [ref] 식의
-- 결과가 위치다.
-- 
-- Inductive value : tm -> Prop :=
--   | v_abs : forall x T2 t1,
--       value <{\x:T2, t1}>
--   | v_nat : forall n : nat ,
--       value <{ n }>
--   | v_unit :
--       value <{ unit }>
--   | v_loc : forall l,
--       value <{ loc l }>.
-- 
-- Hint Constructors value : core.
-- 
-- (** Extending substitution to handle the new syntax of terms is
--     straightforward: substituting into a pointer leaves it
--     unchanged.  *)
-- 새 항 구문에 맞춰 치환을 확장하기는 쉽다. 포인터를 치환하면 원래 포인터가 그대로 남는다.
-- Reserved Notation "'[' x ':=' s ']' t"
--      (in custom stlc_tm at level 5, x global, s custom stlc_tm,
--       t custom stlc_tm at next level, right associativity).
-- 
-- Fixpoint subst (x : string) (s : tm) (t : tm) : tm :=
--   match t with
--   (* pure STLC *)
-- 순수 STLC
--   | tm_var y =>
--       if String.eqb x y then s else t
--   | <{\y:T, t1}> =>
--       if String.eqb x y then t else <{\y:T, [x:=s] t1}>
--   | <{t1 t2}> =>
--       <{([x:=s] t1) ([x:=s] t2)}>
--   (* numbers *)
-- 수
--   | tm_const _ =>
--       t
--   | <{succ t1}> =>
--       <{succ [x := s] t1}>
--   | <{pred t1}> =>
--       <{pred [x := s] t1}>
--   | <{t1 * t2}> =>
--       <{ ([x := s] t1) * ([x := s] t2)}>
--   | <{if0 t1 then t2 else t3}> =>
--       <{if0 [x := s] t1 then [x := s] t2 else [x := s] t3}>
--   (* unit *)
-- 단위 타입
--   | <{ unit }> =>
--     t
--   (* references *)
-- 참조
--   | <{ ref t1 }> =>
--       <{ ref ([x:=s] t1) }>
--   | <{ !t1 }> =>
--       <{ !([x:=s] t1) }>
--   | <{ t1 := t2 }> =>
--     <{ ([x:=s] t1) := ([x:=s] t2) }>
--   | <{ loc _ }> =>
--       t
--   end
-- 
-- where "'[' x ':=' s ']' t" := (subst x s t) (in custom stlc_tm) : stlc_scope.
-- 
-- (* ################################################################# *)
-- (** * Pragmatics *)
-- * 참조의 활용
-- 
-- (* ================================================================= *)
-- (** ** Side Effects and Sequencing *)
-- ** 부수 효과와 순차 실행
-- 
-- (** The fact that we've chosen the result of an assignment
--     expression to be the trivial value [unit] allows a nice
--     abbreviation for _sequencing_.  For example, we can write
-- 대입식의 결과를 유일한 유닛 값 [unit]으로 정한 덕분에 _순차 실행_을 간결하게 표기할 수 있다.
-- 예를 들어 다음 식은
-- 
--        r:=succ(!r); !r
-- 
--     as an abbreviation for
-- 아래 식을 줄여 쓴 것이다.
-- 
--        (\x:Unit, !r) (r:=succ(!r)).
-- 
--     This has the effect of reducing two expressions in order and
--     returning the value of the second.  Restricting the type of the
--     first expression to [Unit] helps the typechecker to catch some
--     silly errors by permitting us to throw away the first value only
--     if it is really guaranteed to be trivial.
-- 두 식을 순서대로 축약한 뒤 두 번째 식의 값을 돌려준다. 첫 번째 식의 타입을 [Unit]으로 제한하면
-- 그 결과가 반드시 자명한 값일 때만 버릴 수 있어서 타입 검사기가 부주의한 실수를 일부 잡아낸다.
-- 
--     Notice that, if the second expression is also an assignment, then
--     the type of the whole sequence will be [Unit], so we can validly
--     place it to the left of another [;] to build longer sequences of
--     assignments:
-- 두 번째 식도 대입이라면 전체 식의 타입도 [Unit]이다. 따라서 이 식을 다시 [;] 왼쪽에 놓아 대입을
-- 더 길게 이어 쓸 수 있다.
-- 
--        r:=succ(!r); r:=succ(!r); r:=succ(!r); r:=succ(!r); !r
-- *)
-- (** Formally, we introduce sequencing as a _derived form_
--     [tseq] that expands into an abstraction and an application. *)
-- 형식적으로는 순차 실행을 추상화와 적용으로 전개되는 _파생 구문_ [tseq]로 도입한다.
-- 
-- Definition x : string := "x".
-- Definition y : string := "y".
-- Definition z : string := "z".
-- Hint Unfold x : core.
-- Hint Unfold y : core.
-- Hint Unfold z : core.
-- 
-- Definition tseq t1 t2 :=
--   <{ (\ x : Unit, t2)  t1 }>.
-- 
-- Notation "t1 ; t2" := (tseq t1 t2) (in custom stlc_tm at level 3) : stlc_scope.
-- 
-- (* ================================================================= *)
-- (** ** References and Aliasing *)
-- ** 참조와 별칭
-- 
-- (** It is important to bear in mind the difference between the
--     _reference_ that is bound to some variable [r] and the _cell_
--     in the store that is pointed to by this reference.
-- 변수 [r]에 묶인 _참조_와 그 참조가 가리키는 저장소의 _셀_은 구분해야 한다.
-- 
--     If we make a copy of [r], for example by binding its value to
--     another variable [s], what gets copied is only the reference,
--     not the contents of the cell itself.
-- 예를 들어 [r]의 값을 다른 변수 [s]에 묶어 복사하면 참조만 복사되고 셀의 내용은 복사되지 않는다.
-- 
--     For example, after reducing
-- 예를 들어 다음 식을 축약하고 나면
-- 
--       let r = ref 5 in
--       let s = r in
--       s := 82;
--       (!r)+1
-- 
--     the cell referenced by [r] will contain the value [82], while the
--     result of the whole expression will be [83].  The references [r]
--     and [s] are said to be _aliases_ for the same cell. *)
-- [r]이 가리키는 셀에는 값 [82]가 들어 있고 식 전체의 결과는 [83]이다. 이때 참조 [r]과 [s]를 같은
-- 셀의 _별칭_이라고 한다.
-- 
-- (** The possibility of aliasing can make programs with references
--     quite tricky to reason about.  For example, the expression
-- 별칭이 생길 수 있어서 참조를 사용하는 프로그램의 동작을 추론하기가 꽤 까다롭다. 예를 들어 다음
-- 식은
-- 
--       r := 5; r := !s
-- 
--     assigns [5] to [r] and then immediately overwrites it with [s]'s
--     current value; this has exactly the same effect as the single
--     assignment
-- [r]에 [5]를 대입한 직후 그 자리에 [s]의 현재 값을 덮어쓴다. 따라서 다음 한 번의 대입과 효과가
-- 정확히 같다.
-- 
--       r := !s
-- 
--     _unless_ we happen to do it in a context where [r] and [s] are
--     aliases for the same cell!
-- 단, [r]과 [s]가 같은 셀의 별칭인 상황에서 실행하면 이야기가 _달라진다_!
-- 
--       let r = ref 0 in
--       let s = r in
--       r := 5; r := !s
-- *)
-- 
-- (* ================================================================= *)
-- (** ** Shared State *)
-- ** 공유 상태
-- 
-- (** Of course, aliasing is also a large part of what makes references
--     useful.  In particular, it allows us to set up "implicit
--     communication channels" -- shared state -- between different parts
--     of a program.  For example, suppose we define a reference cell and
--     two functions that manipulate its contents:
-- 물론 참조가 유용한 이유 중 하나도 별칭이다. 특히 프로그램의 여러 부분이 공유 상태를 통해
-- 암묵적으로 통신할 수 있다. 예를 들어 참조 셀 하나와 그 내용을 바꾸는 함수 두 개를 다음처럼
-- 정의한다고 하자.
-- 
--       let c = ref 0 in
--       let incc = \_:Unit, (c := succ (!c); !c) in
--       let decc = \_:Unit, (c := pred (!c); !c) in
--       ...
-- *)
-- 
-- (** Note that, since their argument types are [Unit], the
--     arguments to the abstractions in the definitions of [incc] and
--     [decc] are not providing any useful information to the bodies of
--     these functions (using the wildcard [_] as the name of the bound
--     variable is a reminder of this).  Instead, their purpose of these
--     abstractions is to "slow down" the execution of the function
--     bodies.  Since function abstractions are values, the two [let]s are
--     executed simply by binding these functions to the names [incc] and
--     [decc], rather than by actually incrementing or decrementing [c].
--     Later, each call to one of these functions results in its body
--     being executed once and performing the appropriate mutation on
--     [c].  Such functions are often called _thunks_.
-- [incc]와 [decc]의 정의에서 추상화의 인자 타입은 [Unit]이므로 인자는 함수 본문에 유용한 정보를
-- 주지 않는다. 바인딩되는 변수 이름에 와일드카드 [_]를 쓴 것도 이 때문이다. 여기서 추상화의 목적은
-- 본문 실행을 ‘미루는’ 데 있다. 함수 추상화는 값이므로 두 [let]은 실제로 [c]를 증가시키거나
-- 감소시키지 않고 함수를 [incc]와 [decc]라는 이름에 묶는다. 이후 두 함수 중 하나를 호출할 때마다
-- 그 본문을 한 번 실행해 [c]를 바꾼다. 이런 함수를 흔히 _성크(thunk)_라고 한다.
-- 
--     In the context of these declarations, calling [incc] results in
--     changes to [c] that can be observed by calling [decc].  For
--     example, if we replace the [...] with [(incc unit; incc unit; decc
--     unit)], the result of the whole program will be [1]. *)
-- 이 선언들이 있는 곳에서는 [incc]를 호출해서 [c]를 변경한 결과를 [decc] 호출로 관찰할 수 있다.
-- 예를 들어 [...] 자리에 [(incc unit; incc unit; decc unit)]를 넣으면 프로그램 전체의 결과는 [1]이다.
-- 
-- (* ================================================================= *)
-- (** ** Objects *)
-- ** 객체
-- 
-- (** We can go a step further and write a _function_ that creates [c],
--     [incc], and [decc], packages [incc] and [decc] together into a
--     record, and returns this record:
-- 한 걸음 더 나아가 [c], [incc], [decc]를 만들고 [incc]와 [decc]를 레코드로 묶어 돌려주는 _함수_를
-- 작성할 수 있다.
-- 
--       newcounter =
--           \_:Unit,
--              let c = ref 0 in
--              let incc = \_:Unit, (c := succ (!c); !c) in
--              let decc = \_:Unit, (c := pred (!c); !c) in
--              {i=incc, d=decc}
-- *)
-- 
-- (** Now, each time we call [newcounter], we get a new record of
--     functions that share access to the same storage cell [c].  The
--     caller of [newcounter] can't get at this storage cell directly,
--     but can affect it indirectly by calling the two functions.  In
--     other words, we've created a simple form of _object_.
-- 이제 [newcounter]를 호출할 때마다 같은 저장 셀 [c]를 공유하는 함수들이 담긴 새 레코드를 얻는다.
-- [newcounter]의 호출자는 셀에 직접 접근할 수는 없지만 두 함수를 호출해 간접적으로 내용을 바꿀 수
-- 있다. 이렇게 간단한 형태의 _객체_를 만들었다.
-- 
--       let c1 = newcounter unit in
--       let c2 = newcounter unit in
--       // we've allocated two separate storage cells now!
--       let r1 = c1.i unit in
--       let r2 = c2.i unit in
--       r2  // yields 1, not 2!
-- *)
-- 
-- (** **** Exercise: 1 star, standard, optional (store_draw)
-- **** 연습문제: 별 1개, 표준, 선택 (store_draw)
-- 
--     Draw (on paper) the contents of the store at the point in
--     execution where the first two [let]s have finished and the third
--     one is about to begin. *)
-- 첫 두 [let]의 실행이 끝나고 세 번째를 시작하기 직전의 저장소 내용을 종이에 그려 보라.
-- 
-- (* FILL IN HERE
-- 
--     [] *)
-- 
-- (* ================================================================= *)
-- (** ** References to Compound Types *)
-- ** 복합 타입에 대한 참조
-- 
-- (** A reference cell need not contain just a number: the primitives
--     we've defined above allow us to create references to values of any
--     type, including functions.  For example, we can use references to
--     functions to give a(n inefficient) implementation of arrays of
--     numbers as follows.
-- 참조 셀에는 수 외에도 여러 값을 담을 수 있다. 앞서 정의한 기본 연산으로 함수를 포함한 모든
-- 타입의 값에 대한 참조를 만들 수 있다. 예를 들어 함수에 대한 참조로 수의 배열을 다음처럼 구현할
-- 수 있다. 다만 효율적이지는 않다.
-- 
--     Write [NatArray] for the type [Ref (Nat->Nat)]. *)
-- [Ref (Nat->Nat)] 타입을 [NatArray]라고 쓰자.
-- 
-- (** Recall the [equal] function from the [MoreStlc] chapter:
-- [MoreStlc] 장의 [equal] 함수를 떠올려 보자.
-- 
--       equal =
--         fix
--           (\eq:Nat->Nat->Bool,
--              \m:Nat, \n:Nat,
--                if m=0 then iszero n
--                else if n=0 then false
--                else eq (pred m) (pred n))
-- *)
-- 
-- (** To build a new array, we allocate a reference cell and fill
--     it with a function that, when given an index, always returns [0].
-- 새 배열을 만들 때는 참조 셀을 할당하고, 어떤 인덱스를 주어도 항상 [0]을 돌려주는 함수를 그 셀에
-- 넣는다.
-- 
--       newarray = \_:Unit, ref (\n:Nat,0)
-- *)
-- 
-- (** To look up an element of an array, we apply the function
--     to the desired index.
-- 배열의 원소를 읽을 때는 원하는 인덱스에 그 함수를 적용한다.
-- 
--       lookup = \a:NatArray, \n:Nat, (!a) n
-- *)
-- 
-- (** The interesting part of the encoding is the [update] function.  It
--     takes an array, an index, and a new value to be stored at that index, and
--     it does its job by creating (and storing in the reference) a new function
--     that, when it is asked for the value at this very index, returns the new
--     value that was given to [update], while on all other indices it passes the
--     lookup to the function that was previously stored in the reference.
-- 이 표현에서 흥미로운 부분은 [update] 함수다. 배열과 인덱스, 그 인덱스에 저장할 새 값을 받아 새
-- 함수를 만든 뒤 참조 셀에 저장한다. 새 함수는 바로 그 인덱스의 값을 요청받으면 [update]에 전달된
-- 새 값을 돌려주고, 다른 모든 인덱스에서는 참조 셀에 전에 들어 있던 함수에 조회를 맡긴다.
-- 
--       update = \a:NatArray, \m:Nat, \v:Nat,
--                    let oldf = !a in
--                    a := (\n:Nat, if equal m n then v else oldf n);
-- *)
-- 
-- (** References to values containing other references can also be very
--     useful, allowing us to define data structures such as mutable
--     lists and trees. *)
-- 다른 참조를 포함한 값에 대한 참조도 유용하다. 이를 이용하면 가변 리스트나 가변 트리 같은 자료
-- 구조를 정의할 수 있다.
-- 
-- (** **** Exercise: 2 stars, standard, especially useful (compact_update)
-- **** 연습문제: 별 2개, 표준, 특히 유용 (compact_update)
-- 
--     If we defined [update] more compactly like this
-- [update]를 다음처럼 더 간결하게 정의한다면
-- 
--       update = \a:NatArray, \m:Nat, \v:Nat,
--                   a := (\n:Nat, if equal m n then v else (!a) n)
-- 
-- would it behave the same? *)
-- 동작도 같을까?
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_compact_update : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Null References *)
-- ** 널 참조
-- 
-- (** There is one final significant difference between our
--     references and C-style mutable variables: in C-like languages,
--     variables holding pointers into the heap may sometimes have the
--     value [NULL].  Dereferencing such a "null pointer" is an error,
--     and results either in a clean exception (Java and C[#]) or in
--     arbitrary and possibly insecure behavior (C and relatives like
--     C++).  Null pointers cause significant trouble in C-like
--     languages: the fact that any pointer might be null means that any
--     dereference operation in the program can potentially fail.
-- 여기서 정의한 참조와 C 방식의 가변 변수 사이에는 중요한 차이가 하나 더 있다. C 계열 언어에서는
-- 힙을 가리키는 포인터 변수의 값이 [NULL]일 수 있다. 이런 ‘널 포인터’를 역참조하면 오류가 난다.
-- Java나 C[#]에서는 예외가 발생하고, C나 C++ 같은 언어에서는 동작을 예측할 수 없어 보안 문제로
-- 이어질 수도 있다. 어떤 포인터든 널일 수 있으므로 프로그램 어디서든 역참조에 실패할 수 있다는
-- 점이 C 계열 언어의 골칫거리다.
-- 
--     Even in ML-like languages, there are sometimes situations where
--     we may or may not have a valid pointer in our hands.  Fortunately,
--     there is no need to extend the basic mechanisms of references to
--     represent such situations: the sum types introduced in the
--     [MoreStlc] chapter already give us what we need.
-- ML 계열 언어에서도 유효한 포인터가 있을 수도, 없을 수도 있는 상황이 생긴다. 이를 표현하기 위해
-- 참조의 기본 기능을 확장할 필요는 없다. [MoreStlc] 장에서 도입한 합 타입이면 충분하다.
-- 
--     First, we can use sums to build an analog of the [option] types
--     introduced in the [Lists] chapter of _Logical Foundations_.
--     Define [Option T] to be an abbreviation for [Unit + T].
-- 먼저 합 타입으로 _Logical Foundations_의 [Lists] 장에서 도입한 [option] 타입에 해당하는 것을
-- 만들 수 있다. [Option T]를 [Unit + T]의 약칭으로 정의하자.
-- 
--     Then a "nullable reference to a [T]" is simply an element of the
--     type [Option (Ref T)].  *)
-- 그러면 ‘널일 수 있는 [T]에 대한 참조’는 단순히 [Option (Ref T)] 타입의 원소다.
-- 
-- (* ================================================================= *)
-- (** ** Garbage Collection *)
-- ** 가비지 컬렉션
-- 
-- (** A last issue that we should mention before we move on with formalizing
--     references is storage _de_-allocation.  We have not provided any
--     primitives for freeing reference cells when they are no longer needed.
--     Instead, like many modern languages (including OCaml, Haskell, Java,
--     etc.) we rely on the run-time system to perform _garbage collection_,
--     automatically identifying and reusing cells that can no longer be
--     reached by the program. *)
-- 참조를 형식화하기 전에 짚어 둘 마지막 주제는 저장 공간의 _할당 해제_다. 여기서는 불필요해진 참조
-- 셀을 해제하는 기본 연산을 제공하지 않았다. OCaml, Haskell, Java 등 현대 언어 다수와 마찬가지로
-- 런타임 시스템의 _가비지 컬렉션_에 의존한다. 프로그램이 더 이상 접근할 수 없는 셀을 런타임이
-- 자동으로 찾아 재사용한다.
-- 
-- (** This is _not_ just a question of taste in language design: it is
--     extremely difficult to achieve type safety in the presence of an
--     explicit deallocation operation.
-- 이는 단순히 언어 설계의 취향만으로 정할 문제가 _아니다_. 명시적인 할당 해제 연산을 제공하면서
-- 타입 안전성을 보장하기는 매우 어렵다.
-- 
--     One reason for this is the familiar _dangling reference_ problem:
--     we allocate a cell holding a number, save a reference to it in
--     some data structure, use it for a while, then deallocate it and
--     allocate a new cell holding a boolean, possibly reusing the same
--     storage.  Now we can have two names for the same storage cell --
--     one with type [Ref Nat] and the other with type [Ref Bool]. *)
-- 그 이유 하나는 잘 알려진 _댕글링 참조_ 문제다. 수를 담는 셀을 할당하고 그 참조를 자료 구조에
-- 보관한 뒤 한동안 사용하다가 해제했다고 하자. 이후 불리언 값을 담는 새 셀을 할당하면 같은 저장
-- 공간을 재사용할 수 있다. 그러면 같은 셀을 가리키는 두 이름 중 하나의 타입은 [Ref Nat]이고 다른
-- 하나의 타입은 [Ref Bool]이 된다.
-- 
-- (** **** Exercise: 2 stars, standard (type_safety_violation)
-- **** 연습문제: 별 2개, 표준 (type_safety_violation)
-- 
--     Show how this can lead to a violation of type safety. *)
-- 이 상황이 어떻게 타입 안전성을 깨뜨릴 수 있는지 보여라.
-- 
-- (* FILL IN HERE *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_type_safety_violation : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Operational Semantics *)
-- * 연산 의미론
-- 
-- (* ================================================================= *)
-- (** ** Locations *)
-- ** 위치
-- 
-- (** The most subtle aspect of the treatment of references
--     appears when we consider how to formalize their operational
--     behavior.  One way to see why is to ask, "What should be the
--     _values_ of type [Ref T]?"  The crucial observation that we need
--     to take into account is that reducing a [ref] operator should
--     _do_ something -- namely, allocate some storage -- and the result
--     of the operation should be a reference to this storage.
-- 참조를 다룰 때 가장 미묘한 문제는 그 동작을 어떻게 형식화할지에서 드러난다. ‘[Ref T] 타입의
-- _값_은 무엇이어야 할까?’라고 물어보면 이유를 알 수 있다. [ref] 연산자를 축약하는 일은 실제로
-- 무언가를 _해야_ 한다. 저장 공간을 할당하고, 연산의 결과로 그 공간에 대한 참조를 내놓아야 한다.
-- 
--     What, then, is a reference?
-- 그렇다면 참조란 무엇일까?
-- 
--     The run-time store in most programming-language implementations is
--     essentially just a big array of bytes.  The run-time system keeps
--     track of which parts of this array are currently in use.  When we
--     need to allocate a new reference cell, we allocate a large enough
--     segment from the free region of the store (4 bytes for integer
--     cells, 8 bytes for cells storing [Float]s, etc.), record somewhere
--     that it is being used, and return the index (typically, a 32- or
--     64-bit integer) of the start of the newly allocated region.  These
--     indices are references.
-- 대부분의 프로그래밍 언어 구현에서 런타임 저장소는 사실상 커다란 바이트 배열이다. 런타임은 배열의
-- 어느 부분을 사용 중인지 추적한다. 새 참조 셀이 필요하면 저장소의 빈 영역에서 충분히 큰 구간을
-- 할당하고(정수 셀은 4바이트, [Float] 셀은 8바이트 등) 그 구간이 사용 중임을 기록한다. 그런 다음
-- 새 구간이 시작되는 인덱스(보통 32비트 또는 64비트 정수)를 돌려준다. 이 인덱스가 바로 참조다.
-- 
--     For present purposes, there is no need to be quite so concrete.
--     We can think of the store as an array of _values_, rather than an
--     array of bytes, abstracting away from the different sizes of the
--     run-time representations of different values.  A reference, then,
--     is simply an index into the store.  (If we like, we can even
--     abstract away from the fact that these indices are numbers, but
--     for purposes of formalization in Rocq it is convenient to use
--     numbers.)  We use the word _location_ instead of _reference_ or
--     _pointer_ to emphasize this abstract quality.
-- 여기서는 그렇게 세부적으로 모델링할 필요가 없다. 저장소를 _값_의 배열로 생각하면 런타임에서
-- 값마다 표현 크기가 다르다는 점을 생략할 수 있다. 그러면 참조는 단순한 저장소 인덱스다. (인덱스가
-- 수라는 사실까지 추상화해도 되지만 Rocq로 형식화할 때는 수를 쓰는 편이 편리하다.) 이처럼
-- 추상적이라는 점을 강조하기 위해 _참조_나 _포인터_ 대신 _위치_라는 말을 쓴다.
-- 
--     Treating locations abstractly in this way will prevent us from
--     modeling the _pointer arithmetic_ found in low-level languages
--     such as C.  This limitation is intentional.  While pointer
--     arithmetic is occasionally very useful, especially for
--     implementing low-level services such as garbage collectors, it
--     cannot be tracked by most type systems: knowing that location [n]
--     in the store contains a [float] doesn't tell us anything useful
--     about the type of location [n+4].  In C, pointer arithmetic is a
--     notorious source of type-safety violations. *)
-- 위치를 이렇게 추상적으로 다루면 C 같은 저수준 언어의 _포인터 산술_은 모델링할 수 없다. 이는
-- 의도적인 제약이다. 포인터 산술은 가비지 컬렉터 같은 저수준 서비스를 구현할 때 유용하지만
-- 대부분의 타입 시스템은 그 결과를 추적할 수 없다. 저장소의 위치 [n]에 [float]가 있다는 사실로는
-- 위치 [n+4]의 타입을 짐작할 수 없다. C에서 포인터 산술은 타입 안전성을 깨뜨리기로 악명이 높다.
-- 
-- (* ================================================================= *)
-- (** ** Stores *)
-- ** 저장소
-- 
-- (** Recall that, in the small-step operational semantics for
--     Imp, the step relation needed to carry along an auxiliary state in
--     addition to the program being executed.  In the same way, once we
--     have added reference cells to the STLC, our step relation must
--     carry along a store to keep track of the contents of reference
--     cells.
-- Imp의 작은 단계 연산 의미론에서 단계 관계는 실행 중인 프로그램과 함께 보조 상태를 전달했다.
-- 마찬가지로 STLC에 참조 셀을 추가하면 셀의 내용을 추적하기 위해 단계 관계가 저장소도 전달해야
-- 한다.
-- 
--     We could re-use the same functional representation we used for
--     states in Imp, but for carrying out the proofs in this chapter it
--     is actually more convenient to represent a store simply as a
--     _list_ of values.  (The reason we didn't use this representation
--     before is that, in Imp, a program could modify any location at any
--     time, so states had to be ready to map _any_ variable to a value.
--     However, in the STLC with references, the only way to create a
--     reference cell is with [ref t1], which puts the value of [t1]
--     in a new reference cell and reduces to the location of the newly
--     created reference cell. When reducing such an expression, we can
--     just add a new reference cell to the end of the list representing
--     the store.) *)
-- Imp의 상태처럼 함수로 표현해도 되지만, 이 장의 증명에서는 저장소를 값의 _리스트_로 나타내는 편이
-- 편리하다. (Imp에서는 프로그램이 언제든 어느 위치나 바꿀 수 있으므로 상태가 _어떤_ 변수에도 값을
-- 대응시킬 수 있어야 했다. 반면 참조를 갖춘 STLC에서는 [ref t1]만이 새 참조 셀을 만든다. 이 식은
-- [t1]의 값을 새 셀에 넣고 그 위치로 축약된다. 따라서 축약할 때 저장소를 나타내는 리스트 끝에 새
-- 셀을 붙이면 된다.)
-- 
-- Definition store := list tm.
-- 
-- (** We use [store_lookup n st] to retrieve the value of the reference
--     cell at location [n] in the store [st].  Note that we must give a
--     default value to [nth] in case we try looking up an index which is
--     too large. (In fact, we never actually do this, but _proving_
--     that we don't will require a bit of work.) *)
-- 저장소 [st]의 위치 [n]에 있는 참조 셀의 값은 [store_lookup n st]으로 읽는다. 너무 큰 인덱스를
-- 조회할 경우를 위해 [nth]에는 기본값을 줘야 한다. (실제로 그런 조회가 일어나지는 않지만, 이를
-- _증명_하려면 조금 수고해야 한다.)
-- 
-- Definition store_lookup (n:nat) (st:store) :=
--   nth n st <{ unit }>.
-- 
-- (** To update the store, we use the [replace] function, which replaces
--     the contents of a cell at a particular index. *)
-- 저장소를 갱신할 때는 특정 인덱스의 셀 내용을 교체하는 [replace] 함수를 사용한다.
-- 
-- Fixpoint replace {A:Type} (n:nat) (x:A) (l:list A) : list A :=
--   match l with
--   | nil    => nil
--   | h :: t =>
--     match n with
--     | O    => x :: t
--     | S n' => h :: replace n' x t
--     end
--   end.
-- 
-- (** As might be expected, we will also need some technical
--     lemmas about [replace]; they are straightforward to prove. *)
-- [replace]에 관한 보조정리도 몇 개 필요하다. 모두 쉽게 증명할 수 있다.
-- 
-- Lemma replace_nil : forall A n (x:A),
--   replace n x nil = nil.
-- Proof.
--   destruct n; auto.
-- Qed.
-- 
-- Lemma length_replace : forall A n x (l:list A),
--   length (replace n x l) = length l.
-- Proof with auto.
--   intros A n x l. generalize dependent n.
--   induction l; intros n.
--     destruct n...
--     destruct n...
--       simpl. rewrite IHl...
-- Qed.
-- 
-- Lemma lookup_replace_eq : forall l t st,
--   l < length st ->
--   store_lookup l (replace l t st) = t.
-- Proof with auto.
--   intros l t st.
--   unfold store_lookup.
--   generalize dependent l.
--   induction st as [|t' st']; intros l Hlen.
--   - (* st = [] *)
--    inversion Hlen.
--   - (* st = t' :: st' *)
--     destruct l; simpl...
--     apply IHst'. simpl in Hlen. lia.
-- Qed.
-- 
-- Lemma lookup_replace_neq : forall l1 l2 t st,
--   l1 <> l2 ->
--   store_lookup l1 (replace l2 t st) = store_lookup l1 st.
-- Proof with auto.
--   unfold store_lookup.
--   induction l1 as [|l1']; intros l2 t st Hneq.
--   - (* l1 = 0 *)
--     destruct st.
--     + (* st = [] *) rewrite replace_nil...
--     + (* st = _ :: _ *) destruct l2... contradict Hneq...
--   - (* l1 = S l1' *)
--     destruct st as [|t2 st2].
--     + (* st = [] *) destruct l2...
--     + (* st = t2 :: st2 *)
--       destruct l2...
--       simpl; apply IHl1'...
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Reduction *)
-- ** 환원
-- 
-- (** Now we can give the rules for the new constructs:
-- 이제 새 구문의 규칙을 제시할 수 있다.
-- 
--                    ------------------------------                  (ST_RefValue)
--                    ref v / st --> loc |st| / st,v
-- 
--                         t1 / st --> t1' / st'
--                     -----------------------------                    (ST_Ref)
--                     ref t1 / st --> ref t1' / st'
-- 
--                                l < |st|
--                      ----------------------------------            (ST_DerefLoc)
--                      !(loc l) / st --> lookup l st / st
-- 
--                         t1 / st --> t1' / st'
--                        -----------------------                       (ST_Deref)
--                        !t1 / st --> !t1' / st'
-- 
--                                l < |st|
--                 ------------------------------------------         (ST_Assign)
--                 loc l := v / st --> unit / replace l v st
-- 
--                         t1 / st --> t1' / st'
--                  -----------------------------------               (ST_Assign1)
--                  t1 := t2 / st --> t1' := t2 / st'
-- 
--                         t2 / st --> t2' / st'
--                  -----------------------------------               (ST_Assign2)
--                  v1 := t2 / st --> v1 := t2' / st'
-- *)
-- 
-- (** Next, we need to extend the operational semantics to take
--     stores into account.  Since the result of reducing an expression
--     will in general depend on the contents of the store in which it is
--     reduced, the evaluation rules should take not just a term but
--     also a store as argument.  Furthermore, since the reduction of a
--     term can cause side effects on the store, and these may affect the
--     reduction of other terms in the future, the reduction rules need
--     to return a new store.  Thus, the shape of the single-step
--     reduction relation needs to change from [t --> t'] to [t / st --> t' /
--     st'], where [st] and [st'] are the starting and ending states of
--     the store.
-- 이제 저장소를 고려하도록 연산 의미론을 확장해야 한다. 일반적으로 식의 축약 결과는 그때의 저장소
-- 내용에 의존하므로 평가 규칙은 항과 저장소를 함께 인자로 받아야 한다. 또한 항의 축약이 저장소에
-- 부수 효과를 일으켜 다른 항의 이후 축약에 영향을 줄 수 있으므로 축약 규칙은 새 저장소도 돌려줘야
-- 한다. 따라서 한 단계 축약 관계를 [t --> t']에서 [t / st --> t' / st']로 바꾼다. 여기서 [st]와
-- [st']는 각각 축약 전후의 저장소다.
-- 
--     To carry through this change, we first need to augment all of our
--     existing reduction rules with stores:
-- 이를 위해 먼저 기존의 모든 축약 규칙에 저장소를 추가한다.
-- 
--                                value v2
--                 ------------------------------------- (ST_AppAbs)
--                 (\x:T2,t1) v2 / st --> [x:=v2]t1 / st
-- 
--                         t1 / st --> t1' / st'
--                      --------------------------- (ST_App1)
--                      t1 t2 / st --> t1' t2 / st'
-- 
--                   value v1     t2 / st --> t2' / st'
--                   ---------------------------------- (ST_App2)
--                      v1 t2 / st --> v1 t2' / st'
-- 
--     Note that the first rule here returns the store unchanged, since
--     function application, in itself, has no side effects.  The other
--     two rules simply propagate side effects from premise to
--     conclusion.
-- 첫 번째 규칙은 저장소를 그대로 돌려준다. 함수 적용 자체에는 부수 효과가 없기 때문이다. 나머지 두
-- 규칙은 전제에서 발생한 부수 효과를 결론에 전달한다.
-- 
--     Now, the result of reducing a [ref] expression will be a fresh
--     location; this is why we included locations in the syntax of terms
--     and in the set of values.  It is crucial to note that making this
--     extension to the syntax of terms does not mean that we intend
--     _programmers_ to write terms involving explicit, concrete locations:
--     such terms will arise only as intermediate results during reduction.
--     This may seem odd, but it follows naturally from our design decision
--     to represent the result of every reduction step by a modified _term_.
--     If we had chosen a more "machine-like" model, e.g., with an explicit
--     stack to contain values of bound identifiers, then the idea of adding
--     locations to the set of allowed values might seem more obvious.
-- 이제 [ref] 식을 축약하면 새 위치를 얻는다. 이것이 항의 구문과 값의 집합에 위치를 포함한 이유다.
-- 구문을 확장해도 _프로그래머_가 구체적인 위치를 직접 적지는 않는다. 그런 항은 축약 도중 중간
-- 결과로만 나타난다. 낯설게 보일 수 있지만 각 축약 단계의 결과를 수정된 _항_으로 표현하기로 한
-- 데서 자연스럽게 따라온다. 예를 들어 바인딩된 식별자의 값을 명시적인 스택에 저장하는 식으로
-- 기계에 더 가까운 모델을 택했다면, 허용하는 값의 집합에 위치를 추가하는 일이 더 당연해 보였을
-- 것이다.
-- 
--     In terms of this expanded syntax, we can state reduction rules
--     for the new constructs that manipulate locations and the store.
--     First, to reduce a dereferencing expression [!t1], we must first
--     reduce [t1] until it becomes a value:
-- 확장한 구문을 쓰면 위치와 저장소를 조작하는 새 구문의 축약 규칙을 기술할 수 있다. 먼저 역참조 식
-- [!t1]을 축약하려면 [t1]을 값이 될 때까지 축약한다.
-- 
--                         t1 / st --> t1' / st'
--                        --------------------- (ST_Deref)
--                        !t1 / st --> !t1' / st'
-- 
--     Once [t1] has finished reducing, we should have an expression of
--     the form [!l], where [l] is some location.  (A term that attempts
--     to dereference any other sort of value, such as a function or
--     [unit], is erroneous, as is a term that tries to dereference a
--     location that is larger than the size [|st|] of the currently
--     allocated store; the reduction rules simply get stuck in this
--     case.  The type-safety properties established below assure us
--     that well-typed terms will never misbehave in this way.)
-- [t1]의 축약이 끝나면 식은 어떤 위치 [l]에 대해 [!l] 꼴이어야 한다. (함수나 [unit] 같은 다른
-- 종류의 값을 역참조하는 항은 오류다. 현재 할당된 저장소의 크기 [|st|]를 넘어선 위치를 역참조하는
-- 항도 마찬가지다. 그런 경우에는 적용할 축약 규칙이 없어 막힌다. 아래에서 증명할 타입 안전성
-- 성질은 타입이 올바른 항에서 이런 오류가 발생하지 않음을 보장한다.)
-- 
--                                l < |st|
--                      ---------------------------------- (ST_DerefLoc)
--                      !(loc l) / st --> lookup l st / st
-- 
--     Next, to reduce an assignment expression [t1:=t2], we must first
--     reduce [t1] until it becomes a value (a location), and then
--     reduce [t2] until it becomes a value (of any sort):
-- 대입식 [t1:=t2]를 축약하려면 먼저 [t1]을 값(위치)이 될 때까지 축약하고, 이어서 [t2]를 값(어떤
-- 종류든 가능)이 될 때까지 축약한다.
-- 
--                         t1 / st --> t1' / st'
--                  ----------------------------------- (ST_Assign1)
--                  t1 := t2 / st --> t1' := t2 / st'
-- 
--                         t2 / st --> t2' / st'
--                   --------------------------------- (ST_Assign2)
--                   v1 := t2 / st --> v1 := t2' / st'
-- 
--     Once we have finished with [t1] and [t2], we have an expression of
--     the form [l:=v], which we execute by updating the store to make
--     location [l] contain [v]:
-- [t1]과 [t2]의 축약이 끝나면 식은 [l:=v] 꼴이다. 이를 실행하면 저장소의 위치 [l]에 [v]가
-- 들어가도록 갱신한다.
-- 
--                                l < |st|
--                 -----------------------------------   (ST_Assign)
--                 loc l := v / st --> unit / [l:=v]st
-- 
--     The notation [[l:=v]st] means "the store that maps [l] to [v]
--     and maps all other locations to the same thing as [st.]"  Note
--     that the term resulting from this reduction step is just [unit];
--     the interesting result is the updated store.
-- [[l:=v]st]는 위치 [l]을 [v]에 대응시키고 나머지 모든 위치는 [st.]와 같은 값에 대응시키는
-- 저장소다. 이 단계에서 결과 항은 그저 [unit]이다. 눈여겨볼 결과는 갱신된 저장소다.
-- 
--     Finally, to reduct an expression of the form [ref t1], we first
--     reduce [t1] until it becomes a value:
-- 끝으로 [ref t1] 꼴의 식을 축약하려면 [t1]을 값이 될 때까지 축약한다.
-- 
--                         t1 / st --> t1' / st'
--                     --------------------------- (ST_Ref)
--                     ref t1 / st --> ref t1' / st'
-- 
--     Then, to reduce the [ref] itself, we choose a fresh location at
--     the end of the current store -- i.e., location [|st|] -- and yield
--     a new store that extends [st] with the new value [v].
-- 그런 다음 [ref] 자체를 축약하기 위해 현재 저장소 끝의 새 위치, 즉 [|st|]를 택하고 [st]에 새 값
-- [v]를 추가한 저장소를 돌려준다.
-- 
--                    -------------------------------- (ST_RefValue)
--                    ref v / st --> loc |st| / st,v
-- 
--     The value resulting from this step is the newly allocated location
--     itself.  (Formally, [st,v] means [st ++ v::nil] -- i.e., to add
--     a new reference cell to the store, we append it to the end.)
-- 이 단계의 결괏값은 새로 할당한 위치 자체다. (형식적으로 [st,v]는 [st ++ v::nil]를 뜻한다. 즉
-- 저장소 끝에 새 참조 셀을 붙인다.)
-- 
--     Note that these reduction rules do not perform any kind of
--     garbage collection: we simply allow the store to keep growing
--     without bound as reduction proceeds.  This does not affect the
--     correctness of the results of reduction (after all, the
--     definition of "garbage" is precisely parts of the store that are
--     no longer reachable and so cannot play any further role in
--     reduction), but it means that a naive implementation of our
--     evaluator might run out of memory where a more sophisticated
--     evaluator would be able to continue by reusing locations whose
--     contents have become garbage.
-- 이 축약 규칙들은 가비지 컬렉션을 수행하지 않는다. 축약이 진행됨에 따라 저장소가 제한 없이
-- 자라도록 둔다. ‘쓰레기’는 더 이상 접근할 수 없어 이후 축약에 관여하지 않는 저장소 부분이므로
-- 축약 결과의 정확성에는 영향이 없다. 다만 평가기를 단순하게 구현하면, 더 정교한 평가기가 쓰레기가
-- 차지하던 위치를 재사용해 계속 실행할 수 있는 상황에서도 메모리가 고갈될 수 있다.
-- 
--     Here are the rules again, formally: *)
-- 규칙을 형식적으로 다시 쓰면 다음과 같다.
-- 
-- Reserved Notation "t '/' st '-->' t' '/' st'"
--   (at level 40, st at next level, t' at next level, left associativity).
-- 
-- Inductive step : tm * store -> tm * store -> Prop :=
--   | ST_AppAbs : forall x T2 t1 v2 st,
--          value v2 ->
--          <{ (\x : T2, t1) v2 }> / st --> <{ [x := v2] t1 }> / st
--   | ST_App1 : forall t1 t1' t2 st st',
--          t1 / st --> t1' / st' ->
--          <{ t1 t2 }> / st --> <{ t1' t2 }> / st'
--   | ST_App2 : forall v1 t2 t2' st st',
--          value v1 ->
--          t2 / st --> t2' / st' ->
--          <{ v1 t2 }> / st --> <{ v1 t2' }> / st'
--   (* numbers *)
-- 수
--   | ST_SuccNat : forall (n : nat) st,
--          <{ succ n }> / st --> tm_const (S n) / st
--   | ST_Succ : forall t1 t1' st st',
--          t1 / st --> t1' / st' ->
--          <{ succ t1 }> / st --> <{ succ t1' }> / st'
--   | ST_PredNat : forall (n : nat) st,
--          <{ pred n }> / st --> tm_const (n - 1) / st
--   | ST_Pred : forall t1 t1' st st',
--          t1 / st --> t1' / st' ->
--          <{ pred t1 }> / st --> <{ pred t1' }> / st'
--   | ST_MultNats : forall (n1 n2 : nat) st,
--       <{ n1 * n2 }> / st -->  tm_const (n1 * n2) / st
--   | ST_Mult1 : forall t1 t2 t1' st st',
--          t1 / st --> t1' / st' ->
--          <{ t1 * t2 }> / st --> <{ t1' * t2 }> / st'
--   | ST_Mult2 : forall v1 t2 t2' st st',
--          value v1 ->
--          t2 / st --> t2' / st' ->
--          <{ v1 * t2 }> / st --> <{ v1 * t2' }> / st'
--   | ST_If0 : forall t1 t1' t2 t3 st st',
--          t1 / st --> t1' / st' ->
--          <{ if0 t1 then t2 else t3 }> / st --> <{ if0 t1' then t2 else t3 }> / st'
--   | ST_If0_Zero : forall t2 t3 st,
--          <{ if0 0 then t2 else t3 }> / st --> t2 / st
--   | ST_If0_Nonzero : forall n t2 t3 st,
--          <{ if0 $(S n) then t2 else t3 }> / st --> t3 / st
--   (* references *)
-- 참조
--   | ST_RefValue : forall v st,
--          value v ->
--          <{ ref v }> / st --> <{ loc $(length st) }> / (st ++ v::nil)
--   | ST_Ref : forall t1 t1' st st',
--          t1 / st --> t1' / st' ->
--          <{ ref t1 }> /  st --> <{ ref t1' }> /  st'
--   | ST_DerefLoc : forall st l,
--          l < length st ->
--          <{ !(loc l) }> / st --> <{ $(store_lookup l st) }> / st
--   | ST_Deref : forall t1 t1' st st',
--          t1 / st --> t1' / st' ->
--          <{ ! t1 }> / st --> <{ ! t1' }> / st'
--   | ST_Assign : forall v l st,
--          value v ->
--          l < length st ->
--          <{ (loc l) := v }> / st --> <{ unit }> / replace l v st
--   | ST_Assign1 : forall t1 t1' t2 st st',
--          t1 / st --> t1' / st' ->
--          <{ t1 := t2 }> / st --> <{ t1' := t2 }> / st'
--   | ST_Assign2 : forall v1 t2 t2' st st',
--          value v1 ->
--          t2 / st --> t2' / st' ->
--          <{ v1 := t2 }> / st --> <{ v1 := t2' }> / st'
-- 
-- where "t '/' st '-->' t' '/' st'" := (step (t,st) (t',st')).
-- 
-- (** One slightly ugly point should be noted here: In the
--     [ST_RefValue] rule, we extend the state by writing [st ++ v::nil]
--     rather than the more natural [st ++ [v]].  The reason for this is
--     that the notation we've defined for substitution uses square
--     brackets, which clash with the standard library's notation for
--     lists. *)
-- 여기서 표기가 조금 어색한 부분이 있다. [ST_RefValue] 규칙은 상태를 확장할 때 자연스러워 보이는
-- [st ++ [v]] 대신 [st ++ v::nil]을 쓴다. 치환을 위해 정의한 표기법이 대괄호를 사용해 표준
-- 라이브러리의 리스트 표기법과 충돌하기 때문이다.
-- 
-- Hint Constructors step : core.
-- 
-- Definition multistep := (multi step).
-- Notation "t '/' st '-->*' t' '/' st'" :=
--                (multistep (t,st) (t',st'))
--                (at level 40, st at level 39, t' at level 39).
-- 
-- (* ################################################################# *)
-- (** * Typing *)
-- * 타입 부여
-- 
-- (** The contexts assigning types to free variables are exactly the
--     same as for the STLC: partial maps from identifiers to types. *)
-- 자유 변수에 타입을 부여하는 문맥은 STLC에서와 같다. 식별자에서 타입으로 가는 부분 함수다.
-- 
-- Definition context := partial_map ty.
-- 
-- (* ================================================================= *)
-- (** ** Store typings *)
-- ** 저장소 타이핑
-- 
-- (** Having extended our syntax and reduction rules to accommodate
--     references, our last job is to write down typing rules for the new
--     constructs (and, of course, to check that these rules are sound!).
-- 참조를 다루도록 구문과 축약 규칙을 확장했으니 이제 새 구문의 타이핑 규칙을 쓰고 그 규칙이
-- 건전한지 확인할 차례다.
-- 
--     Naturally, the key question is, "What is the type of a location?"
-- 자연스럽게 ‘위치의 타입은 무엇인가?’라는 질문이 나온다.
-- *)
-- 
-- (** First of all, notice that this question doesn't arise when
--     typechecking terms that programmers actually write.  Concrete
--     location constants arise only in terms that are the intermediate
--     results of reduction; they are not in the language that
--     programmers write.  So we only need to determine the type of a
--     location when we're in the middle of a reduction sequence, e.g.,
--     trying to apply the progress or preservation lemmas.  Thus, even
--     though we normally think of typing as a _static_ program property,
--     it makes sense for the typing of locations to depend on the
--     _dynamic_ progress of the program too.
-- 먼저 프로그래머가 실제로 작성하는 항을 타입 검사할 때는 이 문제가 생기지 않는다. 구체적인 위치
-- 상수는 프로그래머가 쓰는 언어에 없으며, 축약 도중에 얻는 중간 결과에만 나타난다. 따라서 위치의
-- 타입을 알아야 하는 때는 축약 도중, 예를 들어 진행성이나 보존 보조정리를 적용할 때뿐이다. 보통
-- 타이핑은 프로그램의 _정적_ 성질이지만, 위치의 타이핑이 프로그램의 _동적_ 진행 상황에도 의존하는
-- 것은 자연스럽다.
-- 
--     As a first try, note that when we reduce a term containing
--     concrete locations, the type of the result depends on the contents
--     of the store that we start with.  For example, if we reduce the
--     term [!(loc 1)] in the store [[unit, unit]], the result is [unit];
--     if we reduce the same term in the store [[unit, \x:Unit,x]], the
--     result is [\x:Unit,x].  With respect to the former store, the
--     location [1] has type [Unit], and with respect to the latter it
--     has type [Unit->Unit]. This observation leads us immediately to a
--     first attempt at a typing rule for locations:
-- 먼저 구체적인 위치를 포함한 항을 축약하면 결과의 타입이 처음 저장소의 내용에 달려 있다는 점에
-- 주목하자. 예를 들어 [[unit, unit]]에서 [!(loc 1)]을 축약하면 결과가 [unit]이지만, 같은 항을
-- [[unit, \x:Unit,x]]에서 축약하면 결과는 [\x:Unit,x]다. 위치 [1]의 타입은 첫 저장소에서 [Unit],
-- 둘째 저장소에서 [Unit->Unit]이다. 이 관찰을 바탕으로 위치의 타이핑 규칙을 처음에는 다음처럼 써
-- 볼 수 있다.
-- 
--                              Gamma |-- lookup l st : T1
--                              --------------------------
--                              Gamma |-- loc l : Ref T1
-- *)
-- (** That is, to find the type of a location [l], we look up the
--     current contents of [l] in the store and calculate the type [T1]
--     of the contents.  The type of the location is then [Ref T1].
-- 위치 [l]의 타입을 구하려면 저장소에서 [l]의 현재 내용을 찾아 그 내용의 타입 [T1]을 계산한다.
-- 그러면 위치의 타입은 [Ref T1]이다.
-- 
--     Having begun in this way, we need to go a little further to reach a
--     consistent state.  In effect, by making the type of a term depend on
--     the store, we have changed the typing relation from a three-place
--     relation (between contexts, terms, and types) to a four-place relation
--     (between contexts, _stores_, terms, and types).  Since the store is,
--     intuitively, part of the context in which we calculate the type of a
--     term, let's write this four-place relation with the store to the left
--     of the turnstile: [Gamma; st |-- t : T].  Our rule for typing
--     references now has the form
-- 일관성을 유지하려면 한 걸음 더 나아가야 한다. 항의 타입이 저장소에 의존하게 되면서 타이핑 관계가
-- 문맥, 항, 타입 사이의 3항 관계에서 문맥, _저장소_, 항, 타입 사이의 4항 관계로 바뀌었다. 저장소는
-- 항의 타입을 계산하는 문맥의 일부로 볼 수 있으므로 판단 기호 왼쪽에 써서 [Gamma; st |-- t : T]로
-- 나타내자. 이제 참조의 타이핑 규칙은 다음 형태가 된다.
-- 
--                      Gamma; st |-- lookup l st : T1
--                      ------------------------------
--                       Gamma; st |-- loc l : Ref T1
-- *)
-- (**
--     and all the rest of the typing rules in the system are extended
--     similarly with stores.  (The other rules do not need to do anything
--     interesting with their stores -- just pass them from premise to
--     conclusion.)
-- 다른 타이핑 규칙에도 같은 방식으로 저장소를 추가한다. (다른 규칙은 저장소를 특별히 사용하지 않고
-- 전제에서 결론으로 전달하기만 한다.)
-- 
--     However, this rule will not quite do.  For one thing, typechecking
--     is rather inefficient, since calculating the type of a location [l]
--     involves calculating the type of the current contents [v] of [l].  If
--     [l] appears many times in a term [t], we will re-calculate the type of
--     [v] many times in the course of constructing a typing derivation for
--     [t].  Worse, if [v] itself contains locations, then we will have to
--     recalculate _their_ types each time they appear.  Worse yet, the
--     proposed typing rule for locations may not allow us to derive
--     anything at all if the store contains a _cycle_.  For example,
--     there is no finite typing derivation for the location [0] with respect
--     to this store:
-- 하지만 이 규칙에는 문제가 있다. 먼저 위치 [l]의 타입을 구할 때마다 [l]에 들어 있는 값 [v]의
-- 타입을 계산해야 해서 비효율적이다. 항 [t]에 [l]이 여러 번 나오면 [t]의 타이핑 유도를 구성하면서
-- [v]의 타입도 여러 번 계산한다. [v] 자체에 위치들이 들어 있으면 그 위치가 나타날 때마다 _그
-- 타입까지_ 다시 계산한다. 더 심각한 문제는 저장소에 _순환_이 있을 때 이 규칙으로는 아무것도
-- 유도하지 못할 수 있다는 것이다. 예를 들어 다음 저장소에서는 위치 [0]의 타입을 유한하게 유도할 수
-- 없다.
-- 
--    [\x:Nat, (!(loc 1)) x, \x:Nat, (!(loc 0)) x]
-- *)
-- (** **** Exercise: 3 stars, standard (cyclic_store)
-- **** 연습문제: 별 3개, 표준 (cyclic_store)
-- 
--     Can you find a term whose reduction will create this particular
--     cyclic store? *)
-- 축약하면 바로 이 순환 저장소를 만드는 항을 찾을 수 있는가?
-- 
-- Theorem cyclic_store:
--   exists t,
--     t / nil -->*
--     <{ unit }> / (<{ \x:Nat, (!(loc 1)) x }> :: <{ \x:Nat, (!(loc 0)) x }> :: nil).
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** These problems arise from the fact that our proposed
--     typing rule for locations requires us to recalculate the type of a
--     location every time we mention it in a term.  But this,
--     intuitively, should not be necessary.  After all, when a location
--     is first created, we know the type of the initial value that we
--     are storing into it.  Suppose we are willing to enforce the
--     invariant that the type of the value contained in a given location
--     _never changes_; that is, although we may later store other values
--     into this location, those other values will always have the same
--     type as the initial one.  In other words, we always have in mind a
--     single, definite type for every location in the store, which is
--     fixed when the location is allocated.  Then these intended types
--     can be collected together as a _store typing_ -- a finite function
--     mapping locations to types.
-- 문제의 원인은 항에서 위치를 언급할 때마다 그 타입을 다시 계산하는 규칙에 있다. 직관적으로는 이럴
-- 필요가 없다. 위치를 처음 만들 때 이미 저장할 초깃값의 타입을 알기 때문이다. 한 위치에 담긴 값의
-- 타입이 _결코 바뀌지 않는다_는 불변식을 지킨다고 하자. 이후 그 위치에 다른 값을 넣더라도 항상
-- 초깃값과 타입이 같아야 한다. 그러면 저장소의 각 위치에는 할당할 때 정한 타입 하나가 계속
-- 대응한다. 이를 모으면 위치를 타입에 대응시키는 유한 함수인 _저장소 타이핑_을 얻는다.
-- 
--     As with the other type systems we've seen, this conservative typing
--     restriction on allowed updates means that we will rule out as
--     ill-typed some programs that could reduce perfectly well without
--     getting stuck.
-- 앞서 본 다른 타입 시스템과 마찬가지로 허용할 갱신을 이렇게 보수적으로 제한하면, 실제로는 막히지
-- 않고 잘 축약되는 프로그램 중 일부도 타입 오류로 제외된다.
-- 
--     Just as we did for stores, we will represent a store type simply
--     as a list of types: the type at index [i] records the type of the
--     values that we expect to be stored in cell [i]. *)
-- 저장소와 마찬가지로 저장소 타입도 단순히 타입의 리스트로 나타낸다. 인덱스 [i]의 타입은 셀 [i]에
-- 저장될 값에 기대하는 타입이다.
-- 
-- Definition store_ty := list ty.
-- 
-- (** The [store_Tlookup] function retrieves the type at a particular
--     index. *)
-- [store_Tlookup] 함수는 지정된 인덱스의 타입을 가져온다.
-- 
-- Definition store_Tlookup (n:nat) (ST:store_ty) :=
--   nth n ST <{{ Unit }}>.
-- 
-- (** Suppose we are given a store typing [ST] describing the store
--     [st] in which some term [t] will be reduced.  Then we can use
--     [ST] to calculate the type of the result of [t] without ever
--     looking directly at [st].  For example, if [ST] is [[Unit,
--     Unit->Unit]], then we can immediately infer that [!(loc 1)] has
--     type [Unit->Unit].  More generally, the typing rule for locations
--     can be reformulated in terms of store typings like this:
-- 어떤 항 [t]를 축약할 저장소 [st]를 기술하는 저장소 타이핑 [ST]가 주어졌다고 하자. [st]를 직접
-- 살펴보지 않고도 [ST]로 [t]의 결과 타입을 계산할 수 있다. 예를 들어 [ST]가 [[Unit, Unit->Unit]]이면
-- [!(loc 1)]의 타입이 [Unit->Unit]임을 바로 알 수 있다. 일반적으로 위치의 타이핑 규칙을 저장소
-- 타이핑으로 다시 쓰면 다음과 같다.
-- 
--                                  l < |ST|
--                    ----------------------------------------------
--                    Gamma; ST |-- loc l : Ref (store_Tlookup l ST)
-- *)
-- (** That is, as long as [l] is a valid location, we can compute the
--     type of [l] just by looking it up in [ST].  Typing is again a
--     four-place relation, but it is parameterized on a store _typing_
--     rather than a concrete store.  The rest of the typing rules are
--     analogously augmented with store typings. *)
-- 즉 [l]이 유효한 위치이면 [ST]에서 [l]을 조회하는 것만으로 타입을 구할 수 있다. 타이핑은 여전히
-- 4항 관계지만 이제 구체적인 저장소 대신 저장소 _타이핑_을 받는다. 나머지 타이핑 규칙에도 같은
-- 방식으로 저장소 타이핑을 추가한다.
-- 
-- (* ================================================================= *)
-- (** ** The Typing Relation *)
-- ** 타이핑 관계
-- 
-- (** We can now formalize the typing relation for the STLC with
--     references.  Here, again, are the rules we're adding to the base
--     STLC (with numbers and [Unit]): *)
-- 이제 참조를 갖춘 STLC의 타이핑 관계를 형식화할 수 있다. 자연수와 [Unit]이 있는 기본 STLC에
-- 추가할 규칙을 다시 적으면 다음과 같다.
-- 
-- (**
-- 
--                                l < |ST|
--              ----------------------------------------------             (T_Loc)
--              Gamma; ST |-- loc l : Ref (store_Tlookup l ST)
-- 
--                          Gamma; ST |-- t1 : T1
--                      -----------------------------                      (T_Ref)
--                      Gamma; ST |-- ref t1 : Ref T1
-- 
--                       Gamma; ST |-- t1 : Ref T1
--                       -------------------------                       (T_Deref)
--                         Gamma; ST |-- !t1 : T1
-- 
--                       Gamma; ST |-- t1 : Ref T2
--                         Gamma; ST |-- t2 : T2
--                     -----------------------------                    (T_Assign)
--                     Gamma; ST |-- t1 := t2 : Unit
-- *)
-- 
-- Notation "x '|->' v ';' m " := (update m x v)
--   (in custom stlc_tm at level 0, x constr at level 0,
--    v custom stlc_ty, right associativity) : stlc_scope.
-- 
-- Notation "x '|->' v " := (update empty x v)
--   (in custom stlc_tm at level 0, x constr at level 0, v custom stlc_ty) : stlc_scope.
-- 
-- Notation "'empty'" := empty (in custom stlc_tm) : stlc_scope.
-- 
-- Reserved Notation "<{ Gamma '/' ST '|--' t '\in' T }>"
--             (at level 0, Gamma custom stlc_tm at level 200, t custom stlc_tm, T custom stlc_ty).
-- 
-- Inductive has_type (ST : store_ty) : context -> tm -> ty -> Prop :=
--   | T_Var : forall Gamma x T1,
--       Gamma x = Some T1 ->
--       <{ Gamma / ST |-- x \in T1 }>
--   | T_Abs : forall Gamma x T1 T2 t1,
--       <{ x |-> T2; Gamma  / ST |-- t1 \in T1 }> ->
--       <{ Gamma / ST |-- \x:T2, t1 \in T2 -> T1 }>
--   | T_App : forall T1 T2 Gamma t1 t2,
--       <{ Gamma / ST |-- t1 \in T2 -> T1 }> ->
--       <{ Gamma / ST |-- t2 \in T2 }> ->
--       <{ Gamma / ST |-- t1 t2 \in T1 }>
--   | T_Nat : forall Gamma (n : nat),
--       <{ Gamma / ST |-- n \in Nat }>
--   | T_Succ : forall Gamma t1,
--       <{ Gamma / ST |-- t1 \in Nat }> ->
--       <{ Gamma / ST |-- succ t1 \in Nat }>
--   | T_Pred : forall Gamma t1,
--       <{ Gamma / ST |-- t1 \in Nat }> ->
--       <{ Gamma / ST |-- pred t1 \in Nat }>
--   | T_Mult : forall Gamma t1 t2,
--       <{ Gamma / ST |-- t1 \in Nat }> ->
--       <{ Gamma / ST |-- t2 \in Nat }> ->
--       <{ Gamma / ST |-- t1 * t2 \in Nat }>
--   | T_If0 : forall Gamma t1 t2 t3 T0,
--       <{ Gamma / ST |-- t1 \in Nat }> ->
--       <{ Gamma / ST |-- t2 \in T0 }> ->
--       <{ Gamma / ST |-- t3 \in T0 }> ->
--       <{ Gamma / ST |-- if0 t1 then t2 else t3 \in T0 }>
--   | T_Unit : forall Gamma,
--       <{ Gamma / ST |-- unit \in Unit }>
--   | T_Loc : forall Gamma l,
--       l < length ST ->
--       <{ Gamma / ST |-- (loc l) \in Ref $(store_Tlookup l ST) }>
--   | T_Ref : forall Gamma t1 T1,
--       <{ Gamma / ST |-- t1 \in T1 }> ->
--       <{ Gamma / ST |-- (ref t1) \in Ref T1 }>
--   | T_Deref : forall Gamma t1 T1,
--       <{ Gamma / ST |-- t1 \in Ref T1 }> ->
--       <{ Gamma / ST |-- (! t1) \in T1 }>
--   | T_Assign : forall Gamma t1 t2 T2,
--       <{ Gamma / ST |-- t1 \in Ref T2 }> ->
--       <{ Gamma / ST |-- t2 \in T2 }> ->
--       <{ Gamma / ST |-- (t1 := t2) \in Unit }>
-- 
-- where "<{ Gamma '/' ST '|--' t '\in' T }>" := (has_type ST Gamma t T).
-- 
-- Hint Constructors has_type : core.
-- 
-- (** Of course, these typing rules will accurately predict the results
--     of reduction only if the concrete store used during reduction
--     actually conforms to the store typing that we assume for purposes
--     of typechecking.  This proviso exactly parallels the situation
--     with free variables in the basic STLC: the substitution lemma
--     promises that, if [Gamma |-- t : T], then we can replace the free
--     variables in [t] with values of the types listed in [Gamma] to
--     obtain a closed term of type [T], which, by the type preservation
--     theorem will reduce to a final result of type [T] if it yields
--     any result at all.  We will see below how to formalize an
--     analogous intuition for stores and store typings.
-- 물론 축약에 쓰는 실제 저장소가 타입 검사에서 가정한 저장소 타이핑을 따를 때만 이 규칙들이 축약
-- 결과를 정확히 예측한다. 이는 기본 STLC에서 자유 변수를 다룰 때와 정확히 대응한다. 치환
-- 보조정리에 따르면 [Gamma |-- t : T]일 때 [t]의 자유 변수를 [Gamma]가 지정한 타입의 값으로 바꿔
-- 타입이 [T]인 닫힌 항을 얻을 수 있다. 타입 보존 정리에 따라 그 항이 최종 결과를 낸다면 그 결과의
-- 타입도 [T]다. 저장소와 저장소 타이핑에 대해서도 이와 유사한 직관을 어떻게 형식화하는지 아래에서
-- 살펴본다.
-- 
--     However, for purposes of typechecking the terms that programmers
--     actually write, we do not need to do anything tricky to guess what
--     store typing we should use.  Concrete locations arise only in
--     terms that are the intermediate results of reduction; they are
--     not in the language that programmers write.  Thus, we can simply
--     typecheck the programmer's terms with respect to the _empty_ store
--     typing.  As reduction proceeds and new locations are created, we
--     will always be able to see how to extend the store typing by
--     looking at the type of the initial values being placed in newly
--     allocated cells; this intuition is formalized in the statement of
--     the type preservation theorem below.  *)
-- 프로그래머가 실제 작성하는 항을 검사할 때는 어느 저장소 타이핑을 쓸지 애써 추측할 필요가 없다.
-- 구체적인 위치는 축약 도중의 항에만 나타나고 프로그래머가 쓰는 언어에는 없다. 따라서 프로그래머의
-- 항은 _빈_ 저장소 타이핑에서 검사하면 된다. 축약이 진행되어 새 위치가 생길 때마다 새 셀에 넣는
-- 초깃값의 타입을 보면 저장소 타이핑을 어떻게 확장할지 알 수 있다. 아래의 타입 보존 정리가 이
-- 직관을 형식화한다.
-- 
-- (* ################################################################# *)
-- (** * Properties *)
-- * 성질
-- 
-- (** Our final task is to check that standard type safety
--     properties continue to hold for the STLC with references.  The
--     progress theorem ("well-typed terms are not stuck") can be stated
--     and proved almost as for the STLC; we just need to add a few
--     straightforward cases to the proof to deal with the new
--     constructs.  The preservation theorem is a bit more interesting,
--     so let's look at it first.  *)
-- 끝으로 참조를 갖춘 STLC에서도 표준적인 타입 안전성 성질이 성립하는지 확인한다. 진행성
-- 정리(‘타입이 올바른 항은 막히지 않는다’)는 기본 STLC에서와 거의 같은 명제와 증명을 쓴다. 새
-- 구문에 해당하는 간단한 경우 몇 개만 추가하면 된다. 보존 정리가 조금 더 흥미로우므로 먼저
-- 살펴보자.
-- 
-- (* ================================================================= *)
-- (** ** Well-Typed Stores *)
-- ** 타입이 올바른 저장소
-- 
-- (** Since we have extended both the reduction relation (with
--     initial and final stores) and the typing relation (with a store
--     typing), we need to change the statement of preservation to
--     include these parameters.  But clearly we cannot just add stores
--     and store typings without saying anything about how they are
--     related -- i.e., this is wrong: *)
-- 축약 관계에는 처음과 끝의 저장소를, 타이핑 관계에는 저장소 타이핑을 추가했으므로 보존 명제에도
-- 이 매개변수들을 포함해야 한다. 하지만 저장소와 저장소 타이핑 사이의 관계를 명시하지 않고 둘을
-- 추가하기만 해서는 안 된다. 즉 다음 명제는 잘못되었다.
-- 
-- Theorem preservation_wrong : forall ST T t st t' st',
--   <{ empty / ST |-- t \in T }> ->
--   t / st --> t' / st' ->
--   <{ empty / ST |-- t' \in T }>.
-- Abort.
-- 
-- (** If we typecheck with respect to some set of assumptions
--     about the types of the values in the store and then reduce with
--     respect to a store that violates these assumptions, the result
--     will be disaster.  We say that a store [st] is _well typed_ with
--     respect a store typing [ST] if the term at each location [l] in
--     [st] has the type at location [l] in [ST].  Since only closed
--     terms ever get stored in locations (why?), it suffices to type
--     them in the empty context. The following definition of
--     [store_well_typed] formalizes this.  *)
-- 저장소에 담긴 값들의 타입에 대해 몇 가지 가정을 두고 타입 검사를 해 놓고서 그 가정을 어기는
-- 저장소에서 축약하면 문제가 생긴다. [st]의 각 위치 [l]에 있는 항이 [ST]의 위치 [l]에 지정된
-- 타입을 가지면 저장소 [st]는 저장소 타이핑 [ST]에 대해 _타입이 올바르다_고 한다. 위치에 저장되는
-- 것은 닫힌 항뿐이므로(왜일까?) 빈 문맥에서 타입을 검사하면 충분하다. 이를 형식화한 정의가
-- [store_well_typed]다.
-- 
-- 
-- Definition store_well_typed (ST:store_ty) (st:store) :=
--   length ST = length st /\
--   (forall l, l < length st ->
--      <{ empty / ST |-- $(store_lookup l st)
--                            \in $(store_Tlookup l ST) }>).
-- 
-- (** Informally, we will write [ST |-- st] for [store_well_typed ST st]. *)
-- 비형식적으로 [store_well_typed ST st]를 [ST |-- st]라고 쓰겠다.
-- 
-- (** Intuitively, a store [st] is consistent with a store typing
--     [ST] if every value in the store has the type predicted by the
--     store typing.  The only subtle point is the fact that, when typing
--     the values in the store, we supply the very same store typing to
--     the typing relation.  This allows us to type circular stores like
--     the one we saw above. *)
-- 직관적으로 저장소 [st]의 모든 값이 저장소 타이핑 [ST]가 지정한 타입을 가지면 둘은 일치한다.
-- 주의할 점은 저장된 값의 타입을 판단할 때 타이핑 관계에 똑같은 저장소 타이핑을 준다는 것이다.
-- 덕분에 앞에서 본 순환 저장소에도 타입을 부여할 수 있다.
-- 
-- (** **** Exercise: 3 stars, standard (store_not_unique)
-- **** 연습문제: 별 3개, 표준 (store_not_unique)
-- 
--     Can you find a store [st], and two
--     different store typings [ST1] and [ST2] such that both
--     [ST1 |-- st] and [ST2 |-- st]? *)
-- 한 저장소 [st]와 서로 다른 두 저장소 타이핑 [ST1], [ST2]를 찾아 [ST1 |-- st]와 [ST2 |-- st]가
-- 모두 성립하게 할 수 있는가?
-- 
-- (* FILL IN HERE *)
-- 
-- Theorem store_not_unique:
--   exists st, exists ST1, exists ST2,
--     store_well_typed ST1 st /\
--     store_well_typed ST2 st /\
--     ST1 <> ST2.
-- Proof.
--   (* FILL IN HERE *) Admitted.
-- (** [] *)
-- 
-- (** We can now state something closer to the desired preservation
--     property: *)
-- 이제 원했던 보존 성질에 조금 더 가까운 명제를 쓸 수 있다.
-- 
-- Theorem preservation_lesswrong : forall ST T t st t' st',
--   <{ empty / ST |-- t \in T }> ->
--   t / st --> t' / st' ->
--   store_well_typed ST st ->
--   <{ empty / ST |-- t' \in T }>.
-- Abort.
-- 
-- (** This statement is fine for all of the reduction rules except
--     the allocation rule [ST_RefValue].  The problem is that this rule
--     yields a store with a larger domain than the initial store, which
--     falsifies the conclusion of the above statement: if [st'] includes
--     a binding for a fresh location [l], then [l] cannot be in the
--     domain of [ST], and it will not be the case that [t'] (which
--     definitely mentions [l]) is typable under [ST]. *)
-- 할당 규칙 [ST_RefValue]를 제외한 모든 축약 규칙에서는 이 명제가 성립한다. 할당 후의 저장소는
-- 정의역이 더 넓어서 결론이 깨진다. [st']에 새 위치 [l]에 대한 바인딩이 있으면 [l]은 [ST]의
-- 정의역에 없으므로 [l]을 반드시 포함하는 [t']에는 [ST] 아래에서 타입을 부여할 수 없다.
-- 
-- (** For example, the term [ref 5] is typeable in the empty context and
--     empty store typing, but it steps to [loc 0], which is not typeable
--     with an empty store typing. *)
-- 예를 들어 빈 문맥과 빈 저장소 타이핑에서 항 [ref 5]에 타입을 부여할 수 있지만, 이를 한 단계
-- 축약한 [loc 0]에는 빈 저장소 타이핑에서 타입을 부여할 수 없다.
-- 
-- (* ================================================================= *)
-- (** ** Extending Store Typings *)
-- ** 저장소 타이핑의 확장
-- 
-- (** Evidently, since the store can increase in size during
--     reduction, we need to allow the store _typing_ to grow during
--     reduction as well. This motivates the following definition.  We
--     say that the store type [ST'] _extends_ [ST] if [ST'] is just [ST]
--     with some new types added to the end. *)
-- 축약 도중 저장소가 커질 수 있으므로 저장소 _타이핑_도 함께 커질 수 있어야 한다. 이를 위해 다음과
-- 같이 정의한다. 저장소 타입 [ST']가 [ST] 끝에 새 타입 몇 개를 붙인 것이면 [ST']가 [ST]를
-- _확장한다_고 한다.
-- 
-- Inductive extends : store_ty -> store_ty -> Prop :=
--   | extends_nil  : forall ST',
--       extends ST' nil
--   | extends_cons : forall x ST' ST,
--       extends ST' ST ->
--       extends (x::ST') (x::ST).
-- 
-- (** For example, the store typing [ [Nat] ] with a single location of
--     type [Nat] extends the empty store typing. *)
-- 예를 들어 타입이 [Nat]인 위치 하나를 갖는 저장소 타이핑 [ [Nat] ]은 빈 저장소 타이핑을 확장한다.
-- 
-- Hint Constructors extends : core.
-- 
-- (** We'll need a few technical lemmas about extended contexts.
-- 확장된 문맥에 대한 보조정리가 몇 개 필요하다.
-- 
--     First, looking up a type in an extended store typing yields the
--     same result as in the original: *)
-- 먼저 원래 저장소 타이핑에 있던 타입을 확장된 타이핑에서 조회해도 결과는 같다.
-- 
-- Lemma extends_lookup : forall l ST ST',
--   l < length ST ->
--   extends ST' ST ->
--   store_Tlookup l ST' = store_Tlookup l ST.
-- Proof with auto.
--   intros l ST.
--   generalize dependent l.
--   induction ST as [|a ST2]; intros l ST' Hlen HST'.
--   - (* nil *) inversion Hlen.
--   - (* cons *) unfold store_Tlookup in *.
--     destruct ST'.
--     + (* ST' = nil *) inversion HST'.
--     + (* ST' = a' :: ST'2 *)
--       inversion HST'; subst.
--       destruct l as [|l'].
--       * (* l = 0 *) auto.
--       * (* l = S l' *) simpl. apply IHST2...
--         simpl in Hlen; lia.
-- Qed.
-- 
-- (** Next, if [ST'] extends [ST], the length of [ST'] is at least that
--     of [ST]. *)
-- 다음으로 [ST']가 [ST]를 확장하면 [ST']의 길이는 [ST]의 길이 이상이다.
-- 
-- Lemma length_extends : forall l ST ST',
--   l < length ST ->
--   extends ST' ST ->
--   l < length ST'.
-- Proof with eauto.
--   intros. generalize dependent l. induction H0; intros l Hlen.
--     - inversion Hlen.
--     - simpl in *.
--       destruct l; try lia.
--         apply ->Nat.succ_lt_mono. apply IHextends. lia.
-- Qed.
-- 
-- (** Finally, [ST ++ T] extends [ST], and [extends] is reflexive. *)
-- 마지막으로 [ST ++ T]는 [ST]를 확장하고, [extends]는 반사적이다.
-- 
-- Lemma extends_app : forall ST T,
--   extends (ST ++ T) ST.
-- Proof.
--   induction ST; intros T.
--   auto.
--   simpl. auto.
-- Qed.
-- 
-- Lemma extends_refl : forall ST,
--   extends ST ST.
-- Proof.
--   induction ST; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Preservation, Finally *)
-- ** 보존 정리의 최종 명제
-- 
-- (** We can now give the final, correct statement of the type
--     preservation property: *)
-- 이제 타입 보존 성질의 최종 명제를 정확히 쓸 수 있다.
-- 
-- Definition preservation_theorem := forall ST t t' T st st',
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   t / st --> t' / st' ->
--   exists ST',
--      extends ST' ST /\
--      <{ empty / ST' |-- t' \in T }> /\
--      store_well_typed ST' st'.
-- 
-- (** Note that the preservation theorem merely asserts that there
--     is _some_ store typing [ST'] extending [ST] (i.e., agreeing with
--     [ST] on the values of all the old locations) such that the new
--     term [t'] is well typed with respect to [ST']; it does not tell us
--     exactly what [ST'] is.  It is intuitively clear, of course, that
--     [ST'] is either [ST] or else exactly [ST ++ T1::nil], where [T1]
--     is the type of the value [v1] in the extended store [st ++
--     v1::nil], but stating this explicitly would complicate the
--     statement of the theorem without making it any more useful: the
--     weaker version above is already in the right form (because its
--     conclusion implies its hypothesis) to "turn the crank" repeatedly
--     and conclude that every _sequence_ of reduction steps preserves
--     well-typedness.  Combining this with the progress property, we
--     obtain the usual guarantee that "well-typed programs never go
--     wrong."
-- 보존 정리가 보장하는 것은 [ST]를 확장하는(기존 모든 위치에서 [ST]와 일치하는) _어떤_ 저장소
-- 타이핑 [ST']가 있어 새 항 [t']의 타입이 [ST']에 대해 올바르다는 사실이다. 어느 [ST']인지는
-- 명시하지 않는다. 물론 직관적으로 [ST']는 [ST]이거나 정확히 [ST ++ T1::nil]이다. 여기서 [T1]은
-- 확장된 저장소 [st ++ v1::nil]의 값 [v1]의 타입이다. 이를 명시해도 정리의 활용도는 그대로인데
-- 명제만 복잡해진다. 위의 약한 정리도 결론이 다음 단계의 가정을 함의하므로 반복해서 적용할 수
-- 있다. 이로써 어떤 축약 _열_을 따라서도 타입이 보존된다는 결론을 얻는다. 이를 진행성과 결합하면
-- ‘타입이 올바른 프로그램은 잘못된 상태에 빠지지 않는다’는 통상적인 보장을 얻는다.
-- 
--     In order to prove this, we'll need a few lemmas, as usual. *)
-- 증명에는 늘 그렇듯 보조정리가 몇 가지 필요하다.
-- 
-- (* ================================================================= *)
-- (** ** Substitution Lemma *)
-- ** 치환 보조정리
-- 
-- (** First, we need an easy extension of the standard substitution
--     lemma, along with the same machinery about context invariance that
--     we used in the proof of the substitution lemma for the STLC. *)
-- 먼저 표준 치환 보조정리를 조금 확장해야 한다. STLC의 치환 보조정리를 증명할 때 쓴 문맥 불변성에
-- 관한 결과도 그대로 필요하다.
-- 
-- Lemma weakening : forall Gamma Gamma' ST t T,
--      includedin Gamma Gamma' ->
--      <{ Gamma / ST |-- t \in T }> ->
--      <{ Gamma' / ST |-- t \in T }>.
-- Proof.
--   intros Gamma Gamma' ST t T H Ht.
--   generalize dependent Gamma'.
--   induction Ht; eauto using includedin_update.
-- Qed.
-- 
-- Lemma weakening_empty : forall Gamma ST t T,
--      <{ empty / ST |-- t \in T }> ->
--      <{ Gamma / ST |-- t \in T }>.
-- Proof.
--   intros Gamma ST t T.
--   eapply weakening.
--   discriminate.
-- Qed.
-- 
-- Lemma substitution_preserves_typing : forall Gamma ST x U t v T,
--   <{ x |-> U; Gamma / ST |-- t \in T }> ->
--   <{ empty / ST |-- v \in U }>  ->
--   <{ Gamma / ST |-- [x:=v]t \in T }>.
-- Proof.
--   intros Gamma ST x U t v T Ht Hv.
--   generalize dependent Gamma. generalize dependent T.
--   induction t; intros T Gamma H;
--   (* in each case, we'll want to get at the derivation of H *)
-- 각 경우에 H를 어떻게 유도했는지 살펴본다.
--     inversion H; clear H; subst; simpl; eauto.
--   - (* var *)
-- 변수(var)
--     rename s into y. destruct (String.eqb_spec x y); subst.
--     + (* x=y *)
--       rewrite update_eq in H2.
--       injection H2 as H2; subst.
--       apply weakening_empty. assumption.
--     + (* x<>y *)
--       apply T_Var. rewrite update_neq in H2; auto.
--   - (* abs *)
-- 추상화(abs)
--     rename s into y.
--     destruct (String.eqb_spec x y); subst; apply T_Abs.
--     + (* x=y *)
--       rewrite update_shadow in H5. assumption.
--     + (* x<>y *)
--       apply IHt.
--       rewrite update_permute; auto.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Assignment Preserves Store Typing *)
-- ** 대입은 저장소 타이핑을 보존한다
-- 
-- (** Next, we must show that replacing the contents of a cell in the
--     store with a new value of appropriate type does not change the
--     overall type of the store.  (This is needed for the [ST_Assign]
--     rule.) *)
-- 다음으로 저장소 셀의 내용을 적절한 타입의 새 값으로 바꿔도 전체 저장소의 타입은 변하지 않음을
-- 보여야 한다. ([ST_Assign] 규칙에 필요하다.)
-- 
-- Lemma assign_pres_store_typing : forall ST st l t,
--   l < length st ->
--   store_well_typed ST st ->
--   <{ empty / ST |-- t \in $(store_Tlookup l ST) }> ->
--   store_well_typed ST (replace l t st).
-- Proof with auto.
--   intros ST st l t Hlen HST Ht.
--   inversion HST; subst.
--   split. rewrite length_replace...
--   intros l' Hl'.
--   destruct (l' =? l) eqn: Heqll'.
--   - (* l' = l *)
--     apply eqb_eq in Heqll'; subst.
--     rewrite lookup_replace_eq...
--   - (* l' <> l *)
--     apply eqb_neq in Heqll'.
--     rewrite lookup_replace_neq...
--     rewrite length_replace in Hl'.
--     apply H0...
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Weakening for Stores *)
-- ** 저장소의 약화
-- 
-- (** Finally, we need a lemma on store typings, stating that, if a
--     store typing is extended with a new location, the extended one
--     still allows us to assign the same types to the same terms as the
--     original. *)
-- 끝으로 저장소 타이핑에 새 위치를 추가해도 원래 타입을 부여할 수 있던 항에는 여전히 같은 타입을
-- 부여할 수 있다는 보조정리가 필요하다.
-- 
-- Lemma store_weakening : forall Gamma ST ST' t T,
--   extends ST' ST ->
--   <{ Gamma / ST |-- t \in T }> ->
--   <{ Gamma / ST' |-- t \in T }>.
-- Proof with eauto.
--   intros. induction H0; eauto.
--   - (* T_Loc *)
--     rewrite <- (extends_lookup _ _ ST')...
--     apply T_Loc.
--     eapply length_extends...
-- Qed.
-- 
-- (** We can use the [store_weakening] lemma to prove that if a store is
--     well typed with respect to a store typing, then the store extended
--     with a new term [t] will still be well typed with respect to the
--     store typing extended with [t]'s type. *)
-- [store_weakening] 보조정리로 다음 사실을 증명할 수 있다. 한 저장소 타이핑에 대해 타입이 올바른
-- 저장소에 새 항 [t]를 추가하면, [t]의 타입을 추가한 저장소 타이핑에 대해서도 확장된 저장소의
-- 타입이 올바르다.
-- 
-- Lemma store_well_typed_app : forall ST st t1 T1,
--   store_well_typed ST st ->
--   <{ empty / ST |-- t1 \in T1 }> ->
--   store_well_typed (ST ++ T1::nil) (st ++ t1::nil).
-- Proof with auto.
--   intros.
--   unfold store_well_typed in *.
--   destruct H as [Hlen Hmatch].
--   rewrite app_length, add_comm. simpl.
--   rewrite app_length, add_comm. simpl.
--   split...
--   - (* types match. *)
-- 타입이 일치한다.
--     intros l Hl.
--     unfold store_lookup, store_Tlookup.
--     apply le_lt_eq_dec in Hl; destruct Hl as [Hlt | Heq].
--     + (* l < length st *)
--       apply <-Nat.succ_lt_mono in Hlt.
--       rewrite !app_nth1...
--       * apply store_weakening with ST. apply extends_app.
--         apply Hmatch...
--       * rewrite Hlen...
--     + (* l = length st *)
--       injection Heq as Heq; subst.
--       rewrite app_nth2; try lia.
--       rewrite <- Hlen.
--       rewrite sub_diag. simpl.
--       apply store_weakening with ST...
--       { apply extends_app. }
--       rewrite app_nth2; [|lia].
--       rewrite sub_diag. simpl. assumption.
-- Qed.
-- 
-- (* ================================================================= *)
-- (** ** Preservation! *)
-- ** 보존
-- 
-- (** Now that we've got everything set up right, the proof of
--     preservation is actually quite straightforward.  *)
-- 필요한 준비를 마쳤으므로 보존 증명 자체는 비교적 간단하다.
-- 
-- (** Begin with one technical lemma: *)
-- 먼저 보조정리 하나를 증명한다.
-- 
-- Lemma nth_eq_last : forall A (l:list A) x d,
--   nth (length l) (l ++ x::nil) d = x.
-- Proof.
--   induction l; intros; [ auto | simpl; rewrite IHl; auto ].
-- Qed.
-- 
-- (** And here, at last, is the preservation theorem: *)
-- 마침내 보존 정리를 증명할 차례다.
-- 
-- Theorem preservation : forall ST t t' T st st',
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   t / st --> t' / st' ->
--   exists ST',
--      extends ST' ST /\
--      <{ empty / ST' |-- t' \in T }> /\
--      store_well_typed ST' st'.
-- Proof with eauto using store_weakening, extends_refl.
--   remember empty as Gamma.
--   intros ST t t' T st st' Ht.
--   generalize dependent t'.
--   induction Ht; intros t' HST Hstep;
--     subst; try solve_by_invert; inversion Hstep; subst;
--     try (eauto using store_weakening, extends_refl).
--   (* T_App *)
--   - (* ST_AppAbs *) exists ST.
--     inversion Ht1; subst.
--     split; try split... eapply substitution_preserves_typing...
--   - (* ST_App1 *)
--     eapply IHHt1 in H0...
--     destruct H0 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   - (* ST_App2 *)
--     eapply IHHt2 in H5...
--     destruct H5 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   - (* T_Succ *)
--     + (* ST_Succ *)
--       eapply IHHt in H0...
--       destruct H0 as [ST' [Hext [Hty Hsty]]].
--       exists ST'...
--   - (* T_Pred *)
--     + (* ST_Pred *)
--       eapply IHHt in H0...
--       destruct H0 as [ST' [Hext [Hty Hsty]]].
--       exists ST'...
--   (* T_Mult *)
--   - (* ST_Mult1 *)
--     eapply IHHt1 in H0...
--     destruct H0 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   - (* ST_Mult2 *)
--     eapply IHHt2 in H5...
--     destruct H5 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   - (* T_If0 *)
--     + (* ST_If0_1 *)
--       eapply IHHt1 in H0...
--       destruct H0 as [ST' [Hext [Hty Hsty]]].
--       exists ST'. split...
--   (* T_Ref *)
--   - (* ST_RefValue *)
--     exists (ST ++ T1::nil).
--     inversion HST; subst.
--     split.
--     { apply extends_app. }
--     split.
--     { replace <{{ Ref T1 }}>
--         with <{{ Ref $(store_Tlookup (length st) (ST ++ T1::nil)) }}>.
--       { apply T_Loc.
--         rewrite <- H. rewrite app_length, add_comm. simpl. lia. }
--       unfold store_Tlookup. rewrite <- H. rewrite nth_eq_last.
--       reflexivity. }
--     apply store_well_typed_app; assumption.
--   - (* ST_Ref *)
--     eapply IHHt in H0...
--     destruct H0 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   (* T_Deref *)
--   - (* ST_DerefLoc *)
--     exists ST. split; try split...
--     destruct HST as [_ Hsty].
--     replace T1 with (store_Tlookup l ST).
--     apply Hsty...
--     inversion Ht; subst...
--   - (* ST_Deref *)
--     eapply IHHt in H0...
--     destruct H0 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   (* T_Assign *)
--   - (* ST_Assign *)
--     exists ST. split; try split...
--     eapply assign_pres_store_typing...
--     inversion Ht1; subst...
--   - (* ST_Assign1 *)
--     eapply IHHt1 in H0...
--     destruct H0 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
--   - (* ST_Assign2 *)
--     eapply IHHt2 in H5...
--     destruct H5 as [ST' [Hext [Hty Hsty]]].
--     exists ST'...
-- Qed.
-- 
-- (** **** Exercise: 3 stars, standard, optional (preservation_informal)
-- **** 연습문제: 별 3개, 표준, 선택 (preservation_informal)
-- 
--     Write a careful informal proof of the preservation theorem,
--     concentrating on the [T_App], [T_Deref], [T_Assign], and [T_Ref]
--     cases.
-- [T_App], [T_Deref], [T_Assign], [T_Ref] 경우를 중심으로 보존 정리의 비형식적 증명을 꼼꼼하게
-- 작성하라.
-- 
-- (* FILL IN HERE *)
-- *)
-- 
-- (* Do not modify the following line: *)
-- 다음 줄은 수정하지 않는다.
-- Definition manual_grade_for_preservation_informal : option (nat*string) := None.
-- (** [] *)
-- 
-- (* ================================================================= *)
-- (** ** Progress *)
-- ** 진행성
-- 
-- (** As we've said, progress for this system is pretty easy to prove;
--     the proof is very similar to the proof of progress for the STLC,
--     with a few new cases for the new syntactic constructs. *)
-- 앞서 말했듯 이 시스템의 진행성은 쉽게 증명할 수 있다. STLC의 진행성 증명과 거의 같고 새 구문에
-- 해당하는 경우만 몇 개 추가된다.
-- 
-- Theorem progress : forall ST t T st,
--   <{ empty / ST |-- t \in T }> ->
--   store_well_typed ST st ->
--   (value t \/ exists t' st', t / st --> t' / st').
-- Proof with eauto.
--   intros ST t T st Ht HST. remember empty as Gamma.
--   induction Ht; subst; try solve_by_invert...
--   - (* T_App *)
--     right. destruct IHHt1 as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve_by_invert.
--       destruct IHHt2 as [Ht2p | Ht2p]...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct Ht2p as [t2' [st' Hstep]].
--         exists <{ (\ x0 : T0, t0) t2' }>, st'...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ t1' t2 }>, st'...
--   - (* T_Succ *)
--     right. destruct IHHt as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve [ inversion Ht ].
--       * (* t1 is a const *)
-- t1이 상수다.
--         exists <{ $(S n) }>, st...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ succ t1' }>, st'...
--   - (* T_Pred *)
--     right. destruct IHHt as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve [inversion Ht ].
--       * (* t1 is a const *)
-- t1이 상수다.
--         exists <{ $(n - 1) }>, st...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ pred t1' }>, st'...
--   - (* T_Mult *)
--     right. destruct IHHt1 as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve [inversion Ht1].
--       destruct IHHt2 as [Ht2p | Ht2p]...
--       * (* t2 is a value *)
-- t2가 값이다.
--         inversion Ht2p; subst; try solve [inversion Ht2].
--         exists <{ $(n * n0) }>, st...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct Ht2p as [t2' [st' Hstep]].
--         exists <{ n * t2' }>, st'...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ t1' * t2 }>, st'...
--   - (* T_If0 *)
--     right. destruct IHHt1 as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve [inversion Ht1].
--       destruct n.
--       * (* n = 0 *) exists t2, st...
--       * (* n = S n' *) exists t3, st...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ if0 t1' then t2 else t3 }>, st'...
--   - (* T_Ref *)
--     right. destruct IHHt as [Ht1p | Ht1p]...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ref t1'}>, st'...
--   - (* T_Deref *)
--     right. destruct IHHt as [Ht1p | Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       inversion Ht1p; subst; try solve_by_invert.
--       eexists. eexists. apply ST_DerefLoc...
--       inversion Ht; subst. inversion HST; subst.
--       rewrite <- H...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ ! t1' }>, st'...
--   - (* T_Assign *)
--     right. destruct IHHt1 as [Ht1p|Ht1p]...
--     + (* t1 is a value *)
-- t1은 값이다.
--       destruct IHHt2 as [Ht2p|Ht2p]...
--       * (* t2 is a value *)
-- t2가 값이다.
--         inversion Ht1p; subst; try solve_by_invert.
--         eexists. eexists. apply ST_Assign...
--         inversion HST; subst. inversion Ht1; subst.
--         rewrite H in H4...
--       * (* t2 steps *)
-- t2가 한 단계 환원되는 경우
--         destruct Ht2p as [t2' [st' Hstep]].
--         exists <{ t1 := t2' }>, st'...
--     + (* t1 steps *)
-- t1이 한 단계 환원되는 경우
--       destruct Ht1p as [t1' [st' Hstep]].
--       exists <{ t1' := t2 }>, st'...
-- Qed.
-- 
-- (* ################################################################# *)
-- (** * References and Nontermination *)
-- * 참조와 비종료
-- 
-- (** An important fact about the STLC (proved in chapter [Norm])
--     is that it is is _normalizing_ -- that is, every well-typed term
--     can be reduced to a value in a finite number of steps.
-- STLC의 중요한 성질 가운데 하나는 [Norm] 장에서 증명한 _정규화_다. 즉 타입이 올바른 모든 항을
-- 유한 번 축약해서 값에 도달할 수 있다.
-- 
--     What about STLC + references?  Surprisingly, adding references
--     causes us to lose the normalization property: there exist
--     well-typed terms in the STLC + references which can continue to
--     reduce forever, without ever reaching a normal form! *)
-- 참조를 갖춘 STLC에서는 어떨까? 놀랍게도 참조를 추가하면 정규화 성질을 잃는다. 타입이 올바른데도
-- 정규형에 도달하지 않고 영원히 축약되는 항이 존재한다!
-- 
-- (** How can we construct such a term?  The main idea is to make a
--     function which calls itself.  We first make a function which calls
--     another function stored in a reference cell; the trick is that we
--     then smuggle in a reference to itself!
-- 그런 항을 어떻게 구성할까? 자기 자신을 호출하는 함수를 만들면 된다. 먼저 참조 셀에 저장한 다른
-- 함수를 호출하는 함수를 만든다. 그런 다음 그 셀을 통해 자기 자신을 가리키게 하는 것이 묘수다.
-- 
--    (\r:Ref (Unit -> Unit),
--         r := (\x:Unit,(!r) unit); (!r) unit)
--    (ref (\x:Unit,unit))
-- *)
-- 
-- (** First, [ref (\x:Unit,unit)] creates a reference to a cell of
--     type [Unit -> Unit].  We then pass this reference as the argument
--     to a function which binds it to the name [r], and assigns to it
--     the function [\x:Unit,(!r) unit] -- that is, the function which
--     ignores its argument and calls the function stored in [r] on the
--     argument [unit]; but of course, that function is itself!  To start
--     the divergent loop, we execute the function stored in the cell by
--     evaluating [(!r) unit].
-- 먼저 [ref (\x:Unit,unit)]은 [Unit -> Unit] 타입의 값을 담은 셀에 대한 참조를 만든다. 그 참조를
-- 함수에 인자로 넘겨 [r]이라는 이름에 묶고, 셀에 함수 [\x:Unit,(!r) unit]을 대입한다. 이 함수는
-- 인자를 무시하고 [r]에 저장된 함수에 [unit]을 인자로 넘겨 호출한다. 그런데 그 함수는 바로 자기
-- 자신이다! [(!r) unit]을 평가해 셀에 저장된 함수를 실행하면 끝없이 반복된다.
-- 
--    Here is the divergent term in Rocq: *)
-- 발산하는 항을 Rocq로 쓰면 다음과 같다.
-- 
-- Module ExampleVariables.
-- 
-- Open Scope string_scope.
-- 
-- Definition x := "x".
-- Definition y := "y".
-- Definition r := "r".
-- Definition s := "s".
-- 
-- End ExampleVariables.
-- 
-- Module RefsAndNontermination.
-- Import ExampleVariables.
-- 
-- Definition loop_fun :=
--   <{ \x : Unit, (!r) unit }>.
-- 
-- Definition loop :=
--   <{ (\r : Ref (Unit -> Unit),
--         (( r := loop_fun );
--         ( (! r) unit ) ))
--      (ref (\x : Unit, unit)) }> .
-- (** This term is well typed: *)
-- 이 항은 타입이 올바르다.
-- 
-- Import ListNotations.
-- 
-- Lemma loop_typeable : exists T, <{ empty / [] |-- loop \in T }>.
-- Proof with eauto.
--   eexists. unfold loop. unfold loop_fun.
--   eapply T_App...
--   eapply T_Abs...
--   eapply T_App...
--     eapply T_Abs. eapply T_App. eapply T_Deref. eapply T_Var.
--     rewrite update_neq; [|intros; discriminate].
--     rewrite update_eq. reflexivity. auto.
--   eapply T_Assign.
--     eapply T_Var. rewrite update_eq. reflexivity.
--   eapply T_Abs.
--     eapply T_App...
--       eapply T_Deref. eapply T_Var. reflexivity.
-- Qed.
-- 
-- (** To show formally that the term diverges, we first define the
--     [step_closure] of the single-step reduction relation, written
--     [-->+].  This is just like the reflexive step closure of
--     single-step reduction (which we're been writing [-->*]), except
--     that it is not reflexive: [t -->+ t'] means that [t] can reach
--     [t'] by _one or more_ steps of reduction. *)
-- 항이 발산함을 형식적으로 보이기 위해 우선 한 단계 축약 관계의 [step_closure]를 정의하고 [-->+]라고
-- 쓴다. 이는 지금까지 [-->*]라고 쓴 반사적 단계 폐포와 비슷하지만 반사성을 요구하지 않는다.
-- [t -->+ t']는 [t]가 _한 번 이상_ 축약되어 [t']에 도달한다는 뜻이다.
-- 
-- Inductive step_closure {X:Type} (R: relation X) : X -> X -> Prop :=
--   | sc_one  : forall (x y : X),
--                 R x y -> step_closure R x y
--   | sc_step : forall (x y z : X),
--                 R x y ->
--                 step_closure R y z ->
--                 step_closure R x z.
-- 
-- Definition multistep1 := (step_closure step).
-- Notation "t1 '/' st '-->+' t2 '/' st'" :=
--         (multistep1 (t1,st) (t2,st'))
--         (at level 40, st at level 39, t2 at level 39).
-- 
-- (** Now, we can show that the expression [loop] reduces to the
--     expression [!(loc 0) unit] and the size-one store
--     [[r:=(loc 0)]loop_fun]. *)
-- 이제 식 [loop]가 축약되면 식 [!(loc 0) unit]과 크기가 1인 저장소 [[r:=(loc 0)]loop_fun]을 얻음을
-- 보일 수 있다.
-- 
-- (** As a convenience, we introduce a slight variant of the [normalize]
--     tactic, called [reduce], which tries solving the goal with
--     [multi_refl] at each step, instead of waiting until the goal can't
--     be reduced any more. Of course, the whole point is that [loop]
--     doesn't normalize, so the old [normalize] tactic would just go
--     into an infinite loop reducing it forever! *)
-- 편의를 위해 [normalize] 전술을 약간 바꾼 [reduce]를 도입한다. 이 전술은 목표를 더 이상 축약할 수
-- 없을 때까지 기다리지 않고 매 단계에서 [multi_refl]로 목표를 해결해 본다. 여기서 [loop]는
-- 정규화되지 않으므로 기존의 [normalize]는 계속 축약하다가 무한 루프에 빠질 것이다.
-- 
-- Ltac print_goal := match goal with |- ?x => idtac x end.
-- Ltac reduce :=
--     repeat (print_goal; eapply multi_step ;
--             [ (eauto 10; fail) | compute];
--             try solve [apply multi_refl]).
-- 
-- (** Next, we use [reduce] to show that [loop] steps to
--     [!(loc 0) unit], starting from the empty store. *)
-- 다음으로 [reduce]를 사용해 빈 저장소에서 시작한 [loop]가 [!(loc 0) unit]으로 축약됨을 보인다.
-- 
-- Lemma loop_steps_to_loop_fun :
--   loop / nil -->*
--   <{ (! (loc 0)) unit }> / cons <{ [r := loc 0] loop_fun }> nil.
-- Proof.
--   unfold loop.
--   reduce.
-- Qed.
-- 
-- (** Finally, we show that the latter expression reduces in
--     two steps to itself! *)
-- 마지막으로 이 식을 두 단계 축약하면 자기 자신이 된다는 것을 보인다!
-- 
-- Lemma loop_fun_step_self :
--   <{ (! (loc 0)) unit }> / cons <{ [r := loc 0] loop_fun }> nil -->+
--   <{ (! (loc 0)) unit }> / cons <{ [r := loc 0] loop_fun }> nil.
-- Proof with eauto.
--   unfold loop_fun; simpl.
--   eapply sc_step. apply ST_App1...
--   eapply sc_one. compute. apply ST_AppAbs...
-- Qed.
-- 
-- (** **** Exercise: 4 stars, standard (factorial_ref)
-- **** 연습문제: 별 4개, 표준 (factorial_ref)
-- 
--     Use the above ideas to implement a factorial function in STLC with
--     references.  (There is no need to prove formally that it really
--     behaves like the factorial.  Just uncomment the example below to make
--     sure it gives the correct result when applied to the argument
--     [4].) *)
-- 위의 아이디어를 사용해 참조가 있는 STLC에서 팩토리얼 함수를 구현하라. (실제로 팩토리얼을
-- 계산한다는 사실을 형식적으로 증명할 필요는 없다. 아래 예제의 주석을 풀고 인자 [4]를 주었을 때
-- 결과가 올바른지만 확인하라.)
-- 
-- Definition factorial : tm
--   (* REPLACE THIS LINE WITH ":= _your_definition_ ." *). Admitted.
-- 이 줄을 ":= _your_definition_ ."으로 바꾼다.
-- 
-- Lemma factorial_type : <{ empty / nil |-- factorial \in (Nat -> Nat) }>.
-- Proof with eauto.
--   (* FILL IN HERE *) Admitted.
-- 
-- (** If your definition is correct, you should be able to just
--     uncomment the example below; the proof should be fully
--     automatic using the [reduce] tactic. *)
-- 정의가 올바르면 아래 예제의 주석을 풀기만 하면 된다. [reduce] 전술로 전체 증명이 자동으로
-- 해결되어야 한다.
-- 
-- (*
-- Lemma factorial_4 : exists st,
--   <{ factorial 4 }> / nil -->* tm_const 24 / st.
-- Proof.
--   eexists. unfold factorial. reduce.
-- Qed.
-- *)
-- (** [] *)
-- 
-- (* ################################################################# *)
-- (** * Additional Exercises *)
-- * 추가 연습문제
-- 
-- (** **** Exercise: 5 stars, standard, optional (garbage_collector)
-- **** 연습문제: 별 5개, 표준, 선택 (garbage_collector)
-- 
--     Challenge problem: modify our formalization to include an account
--     of garbage collection, and prove that it satisfies whatever nice
--     properties you can think to prove about it.
-- 도전 문제. 가비지 컬렉션을 다루도록 이 장의 형식화를 수정하고, 가비지 컬렉션에 관해 떠올릴 수
-- 있는 바람직한 성질을 증명하라.
-- 
--     [] *)
-- 
-- End RefsAndNontermination.
-- End STLCRef.
-- 
-- (* 2026-08-24 09:57 *)
