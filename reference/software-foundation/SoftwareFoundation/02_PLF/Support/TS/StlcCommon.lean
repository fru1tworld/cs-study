-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
import Lean
import SoftwareFoundation.«02_PLF».Support.LF.Typeclasses

namespace StlcCommon

declare_syntax_cat stlcQuoted

declare_syntax_cat stlcTy

syntax:max "~" term:max : stlcTy
syntax:max "(" stlcTy ")" : stlcTy
syntax:max ident : stlcTy
syntax:50 stlcTy:51 " → " stlcTy:50 : stlcTy
syntax:50 stlcTy:51 " -> " stlcTy:50 : stlcTy

syntax (name := quotedTy) stlcTy : stlcQuoted

declare_syntax_cat stlcVar

syntax:max (name := objectVar) ident : stlcVar
syntax:max "~" term:max : stlcVar

declare_syntax_cat stlcTm

syntax:max "~" term:max : stlcTm
syntax:max "(" stlcTm ")" : stlcTm
syntax:max ident : stlcTm
syntax:75 stlcTm:75 ppSpace stlcTm:76 : stlcTm
syntax:50 "λ " stlcVar " : " stlcTy " . " stlcTm:50 : stlcTm
syntax:max "[" stlcVar " := " stlcTm "] " stlcTm:max : stlcTm

syntax (name := quotedTm) stlcTm : stlcQuoted

declare_syntax_cat stlcCtx

syntax:max "∅" : stlcCtx
syntax:max "~" term:max : stlcCtx
syntax:max ident : stlcCtx
syntax:max stlcVar " ↦ " stlcTy " ; " stlcCtx : stlcCtx

syntax (name := quotedCtx) stlcCtx : stlcQuoted

syntax (name := quotedJudge) stlcCtx " ⊢ " stlcTm " ⦂ " stlcTy : stlcQuoted

syntax:max (name := bracket) "<{ " stlcQuoted " }>" : term

namespace Elab

open Lean Elab Term Meta Tactic.TryThis

def withSourceInfoOf {kind : Name} (ref : Syntax) (stx : TSyntax kind)
    (canonical := true) : TSyntax kind :=
  let info := SourceInfo.fromRef ref (canonical := canonical)
  ⟨stx.raw.setInfo info⟩

def mkObjectIdentFrom (ref : Syntax) (name : String) : Ident :=
  mkIdentFrom ref (Name.mkSimple name)

/--
Disable the unused-variable linter for our synthetic binder fvars.
A bound object language variable may occur through antiquotation,
so Lean's syntactic check is not accurate; and it would also suggest
invalid binder names like `_X`.

생성한 바인더 자유 변수에 대해 미사용 변수 린터를 끈다. 대상 언어의 묶인 변수가 역인용을 통해
등장할 수 있어 Lean의 구문 검사가 정확하지 않다. 린터가 `_X`처럼 여기서는 유효하지 않은 바인더
이름을 제안할 수도 있다.
-/
@[unused_variables_ignore_fn]
def ignoreUnusedObjectVars : Linter.IgnoreFunction :=
  fun _ stack _ => stack.matches [``StlcCommon.objectVar]

structure Language where
  tyType : Name
  tmType : Name

  arrowCtor : Name
  varCtor   : Name
  appCtor   : Name
  absCtor   : Name

  subst : Name
  hasType  : Name

def Language.mkArrow (lang : Language) (A B : Expr) : Expr :=
  mkApp2 (mkConst lang.arrowCtor) A B

def Language.mkVar (lang : Language) (x : String) : Expr :=
  mkApp (mkConst lang.varCtor) (mkStrLit x)

def Language.mkApp (lang : Language) (f a : Expr) : Expr :=
  mkApp2 (mkConst lang.appCtor) f a

def Language.mkAbs (lang : Language) (x T body : Expr) : Expr :=
  mkApp3 (mkConst lang.absCtor) x T body

/-! See the note on `Language.mkHasType`. -/
-- `Language.mkHasType`에 붙은 설명을 참고하라.
def Language.mkSubst (lang : Language) (x s t : Expr) : TermElabM Expr := do
  let some subst ← resolveId? (mkIdent lang.subst)
    | throwError "unknown declaration `{lang.subst}`"
  return mkApp3 subst x s t

-- Fixed to `PartialMap String Ty`
-- `PartialMap String Ty`로 고정한다.
def Language.ctxType (lang : Language) : Expr :=
  mkApp2 (mkConst ``PartialMap) (mkConst ``String) (mkConst lang.tyType)

def Language.mkEmptyCtx (lang : Language) : TermElabM Expr := do
  let stx ← `(∅)
  elabTermEnsuringType stx lang.ctxType

def Language.mkExtendCtx (_lang : Language) (Γ x T : Expr) : TermElabM Expr :=
  mkAppM ``PartialMap.update #[Γ, x, T]

/-!
Trick: resolve the forward-referenced `hasType` here
so that `HasType` notation is aviable when defining `HasType`.
This relies on Lean's `inductive` elabrator implementation detail:
an auxiliary fvar of the inductive type being defined is created
before the consturctors are elaborated to represent this inductive type,
because the constructors need to refer the inductive type.
So once we resolve `HasType`, that auxiliary fvar is correctly used.
I (berberman) think this is better than macro-based notation with `set_option hygiene false`.

여기서 앞을 참조하는 `hasType`을 먼저 해석해 `HasType` 자체를 정의할 때도 `HasType` 표기를 쓸 수
있게 한다. 이는 Lean의 `inductive` 정교화 구현에 의존한다. 생성자가 귀납 타입을 참조해야 하므로
생성자들을 정교화하기 전에 정의 중인 귀납 타입을 대표하는 보조 자유 변수를 만든다. 따라서 여기서
`HasType`을 해석하면 그 보조 자유 변수를 올바르게 사용한다. 작성자(berberman)는
`set_option hygiene false`를 쓴 매크로 표기보다 이 방식이 낫다고 본다.
-/
def Language.mkHasType (lang : Language) (Γ t T : Expr) : TermElabM Expr := do
  let some hasType ← resolveId? (mkIdent lang.hasType)
    | throwError "unknown declaration `{lang.hasType}`"
  return mkApp3 hasType Γ t T

structure Binding where
  name : String
  fvar : Expr
  lctx : LocalContext

abbrev Scope := List Binding
abbrev FVars := List Binding

def identString (id : Ident) : String :=
  id.getId.eraseMacroScopes.toString

def lookupBinding
    (Γ : List Binding)
    (name : String) : Option Binding :=
  Γ.find? fun b =>
    b.name == name


def addBindingInfo
    (id : Ident)
    (binding : Binding)
    (isBinder := false) : TermElabM Unit :=
  addTermInfo' id binding.fvar (lctx? := some binding.lctx) (isBinder := isBinder)


def mkSyntheticBinding
    (lang : Language)
    (id : Ident) : TermElabM Binding :=
  withLocalDeclD id.getId (mkConst lang.tmType) fun fvar => do
    let lctx ← getLCtx
    return {
      name := identString id
      fvar
      lctx
    }

def mkBinder
    (lang : Language)
    (id : Ident) : TermElabM Binding := do
  let binding ← mkSyntheticBinding lang id
  addBindingInfo id binding (isBinder := true)
  return binding

inductive IdentRole where
  | term
  | type
  | name
  | context
  deriving Repr, BEq

def IdentRole.desc : IdentRole → String
  | term => "term"
  | type => "type"
  | name => "name"
  | context => "context"

inductive IndentKind where
  | object
  | metavar
  deriving Repr, BEq

def isGreek (c : Char) : Bool :=
  let n := c.val.toNat
  decide (
    -- Greek and Coptic
-- 그리스 문자 및 콥트 문자
    (0x0370 ≤ n ∧ n ≤ 0x03ff) ∨
    -- Greek Extended
-- 확장 그리스 문자
    (0x1f00 ≤ n ∧ n ≤ 0x1fff)
  )

def classifyIdent? (id : Ident) :
    Option (IndentKind × String) := do
  let Name.str .anonymous s ← id.getId.eraseMacroScopes
    | failure
  -- reject «a.b»
-- «a.b»를 거부한다.
  if s.isEmpty || s.contains '.' then
    failure
  let c := s.front
  if c.isUpper then
    return (.object, s)
  else if c.isLower || isGreek c then
    return (.metavar, s)
  else failure

def resolveMetaIdent (lang : Language) (role : IdentRole)
    (expectedType : Expr) (id : Ident) : TermElabM Expr := do

  let some (.metavar, name) := classifyIdent? id
    | throwErrorAt id "expected a metalanguage identifier"

  -- Used only by error branches
-- 오류 분기에서만 사용한다.
  let getCandidates := do
    let mut result := #[]
    for decl in (← getLCtx) do
      unless decl.isImplementationDetail do
        if ← withNewMCtxDepth <|
            isDefEq decl.type expectedType then
          result := result.push decl
    return result

  -- Give one obvious local-variable replacement
-- 명백하게 대응하는 지역 변수 하나를 대안으로 제안한다.
  let suggestCandidate (decl : LocalDecl) : TermElabM Unit := do
    let candidate := mkIdentFrom id decl.userName.eraseMacroScopes
    let term : Term := ⟨candidate.raw⟩

    -- quote the Lean variable if its name is in the form of object language variable name
-- Lean 변수 이름이 대상 언어의 변수 이름 형식이면 인용 표기를 사용한다.
    let bare :=
      match classifyIdent? candidate with
      | some (.metavar, _) => true
      | _ => false

    let suggestion ←
      match role with
      | .term =>
          if bare then
            `(stlcTm| $candidate:ident)
          else
            `(stlcTm| ~$term)
      | .type =>
          if bare then
            `(stlcTy| $candidate:ident)
          else
            `(stlcTy| ~$term)
      | .name =>
          if bare then
            `(stlcVar| $candidate:ident)
          else
            `(stlcVar| ~$term)
      | .context =>
          if bare then
            `(stlcCtx| $candidate:ident)
          else
            `(stlcCtx| ~$term)

    addSuggestion id { suggestion }

  -- Main logic starts here
-- 주요 처리는 여기서 시작한다.
  let some e ← resolveId? id (withInfo := false)
    | -- we failed to find `id`
-- `id`를 찾지 못했다.
      do
        let candidates ← getCandidates

        if let some candidate := candidates[0]? then
          suggestCandidate candidate

        match role with
        | .name =>
            let s : Term := ⟨Syntax.mkStrLit name⟩
            let suggestion ← `(stlcVar| ~$s)
            addSuggestion id { suggestion }
        | .term =>
            let var : Term := mkIdent lang.varCtor
            let s : Term := ⟨Syntax.mkStrLit name⟩
            let app ← `($var $s)
            let suggestion ← `(stlcTm| ~$app)
            addSuggestion id { suggestion }
        | .type | .context => pure ()

        throwErrorAt id m!"unknown metalanguage {role.desc} identifier `{name}`"

  -- we found `id`
-- `id`를 찾았다.
  let actualType ← inferType e

  -- add back if we want to only accept local variable but not global constant
  -- unless e.isFVar do
  --   let term : Term := ⟨id.raw⟩
  --   let suggestion : SuggestionText ←
  --     match role with
-- 전역 상수를 제외하고 지역 변수만 허용하려면 다음 검사를 다시 추가한다. unless e.isFVar do let
-- term : Term := ⟨id.raw⟩ let suggestion : SuggestionText ← match role with
  --     | .term => `(stlcTm| ~$term)
  --     | .type => `(stlcTy| ~$term)
  --     | .name => `(stlcVar| ~$term)
  --     | .context => `(stlcCtx| ~$term)

  --   addSuggestion id { suggestion }

  --   throwErrorAt id m!"\
  --   `{name}` resolves to a Lean declaration, not a local {role.desc} variable; \
  --   use `~{name}`"

  -- Actual elaboration
-- 실제 정교화
  if ← commitWhen <| isDefEq actualType expectedType then
    addTermInfo' id e
    return e

  -- Diagnostics only from here on
-- 여기부터는 진단만 처리한다.
  let actualType ← instantiateMVars actualType
  let expectedType ← instantiateMVars expectedType

  let candidates ← getCandidates

  if let some candidate := candidates[0]? then
    suggestCandidate candidate

  -- special check for cases like `fun (x : String) => <{ λ x : τ . x }>`:
  -- the occurrence of `x` is syntactically meta, but Lean variable `x` is a `String` instead of `Tm`
-- `fun (x : String) => <{ λ x : τ . x }>` 같은 경우를 별도로 검사한다. `x`의 출현은 구문상 메타
-- 수준이지만 Lean 변수 `x`의 타입은 `Tm`이 아니라 `String`이다.
  if role == .term &&  (← withNewMCtxDepth <| isDefEq actualType (mkConst ``String)) then
    let var : Term := mkIdent lang.varCtor
    let x : Term := ⟨id.raw⟩
    let app ← `($var $x)
    let suggestion ← `(stlcTm| ~$app)
    addSuggestion id { suggestion }

  if role == .name then
    let s : Term := ⟨Syntax.mkStrLit name⟩
    let suggestion ← `(stlcVar| ~$s)
    addSuggestion id { suggestion }

  throwErrorAt id m!"\
  metalanguage {role.desc} identifier `{name}` has type
    {actualType}
  but this position expects
    {expectedType}"

def elabStlcVarName (lang : Language) (x : TSyntax `stlcVar) : TermElabM Expr := do
  match x with
  | `(stlcVar| ~$e:term) =>
      elabTermEnsuringType e (mkConst ``String)
  | `(stlcVar| $id:ident) =>
      match classifyIdent? id with
      | some (.object, name) => return mkStrLit name
      | some (.metavar, _) =>
          resolveMetaIdent lang .name (mkConst ``String) id
      | none => throwErrorAt id "\
invalid bare name

Use an uppercase Latin identifier for an object-language name, \
a lowercase/Greek identifier for a Lean String variable, or \
explicit `~...` for a Lean expression."
  | _ => throwUnsupportedSyntax

def elabStlcBinder
    (lang : Language)
    (Γ : Scope)
    (x : TSyntax `stlcVar) :
    TermElabM (Expr × Scope) := do
  match x with
  | `(stlcVar| ~$e:term) => do
      let name ← elabTermEnsuringType e (mkConst ``String)
      return (name, Γ)
  | `(stlcVar| $id:ident) =>
      match classifyIdent? id with
      | some (.object, name) => do
          -- Static object binder.
-- 정적인 대상 언어 바인더다.
          let binding ← mkBinder lang id
          return (mkStrLit name, binding :: Γ)
      | some (.metavar, _) => do
          -- Lean String variable: dynamic binder name.
-- Lean String 변수의 값을 동적 바인더 이름으로 쓴다.
          let name ← resolveMetaIdent lang .name (mkConst ``String) id
          return (name, Γ)
      | none => throwErrorAt id "\
invalid bare binder name

Use an uppercase Latin identifier for a static object-language binder, \
a lowercase/Greek identifier for a Lean String variable, or \
explicit `~...` for an arbitrary Lean name expression."

  | _ => throwUnsupportedSyntax

/-!
Two different continuations:

서로 다른 두 후속 처리가 있다.
* `recur` elaborates a child using the complete language.

* `recur`는 전체 언어를 사용해 자식 노드를 정교화한다.
* `k` continues with the next handler when this handler does not recognize

* `k`는 이 처리기가
  the current syntax node.

현재 구문 노드를 인식하지 못할 때 다음 처리기로 넘긴다.
-/

abbrev TyElab := TSyntax `stlcTy → TermElabM Expr

abbrev TyElabHandler := (recur : TyElab) → (k : TyElab) → TyElab

abbrev TmElab :=
  Scope →
  FVars →
  TSyntax `stlcTm →
  TermElabM (Expr × FVars)

abbrev TmElabHandler := (recur : TmElab) → (k : TmElab) → TmElab

def TyElabHandler.orElse
    (first second : TyElabHandler) :
    TyElabHandler :=
  fun recur k => first recur (second recur k)

def TmElabHandler.orElse
    (first second : TmElabHandler) :
    TmElabHandler :=
  fun recur k => first recur (second recur k)

def unsupportedTy (lang : Language) : TyElab :=
  fun T => do
    match T with
    | `(stlcTy| $id:ident) =>
        match classifyIdent? id with
        | some (.object, name) => do
            -- All handlers declined this uppercase identifier.
            -- Before throwing unknown object type error, check whether there
            -- happens to be a same-named Lean local of the target `Ty` type
            -- to give a useful diagnostic for `T : Ty`.
-- 모든 처리기가 이 대문자 식별자를 처리하지 못했다. 모르는 대상 언어 타입이라는 오류를 내기 전에
-- 같은 이름의 Lean 지역 변수가 목표 타입 `Ty`로 선언되어 있는지 확인한다. `T : Ty` 같은 경우에 더
-- 유용한 진단을 제공할 수 있다.
            let e? ← resolveId? id (withInfo := false)
            if let some e := e? then
              if e.isFVar then
                let actualType ← inferType e
                if ← withNewMCtxDepth <| isDefEq actualType (mkConst lang.tyType) then
                  let term : Term := ⟨id.raw⟩
                  let suggestion ← `(stlcTy| ~$term)
                  addSuggestion id { suggestion }
                  throwErrorAt id m!"\
`{name}` starts with an uppercase Latin letter, so it denotes an \
object-language type here, not the Lean variable `{name}`.

This language has no object-language type named `{name}`.
Use `~{name}`, or rename the Lean variable to a lowercase/Greek name \
such as `τ`."
            throwErrorAt id m!"unknown object-language type `{name}`"
        | _ => throwUnsupportedSyntax
    | _ => throwUnsupportedSyntax

def unsupportedTm : TmElab :=
  fun _ _ _ => throwUnsupportedSyntax

/-- Handles:
* `~` antiquotation

* `~` 역인용
* parentheses

* 괄호
* arrows

* 화살표
* implicit Lean `Ty` antiquotation

* Lean의 `Ty`에 대한 암시적 역인용
-/
def commonTyHandler (lang : Language) : TyElabHandler :=
  fun recur k T => do
    match T with
    | `(stlcTy| ~$e:term) =>
        elabTermEnsuringType e (mkConst lang.tyType)
    | `(stlcTy| ($T:stlcTy)) =>
        recur T
    | `(stlcTy| $A:stlcTy → $B:stlcTy) => do
        let A ← recur A
        let B ← recur B
        return lang.mkArrow A B
    | `(stlcTy| $A:stlcTy -> $B:stlcTy) => do
        let A ← recur A
        let B ← recur B
        return lang.mkArrow A B
    | `(stlcTy| $id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) =>
            resolveMetaIdent lang .type (mkConst lang.tyType) id
        | some (.object, _) => k T -- handled by downstream
-- 다음 단계의 처리기가 담당한다.
        | none => throwErrorAt id "\
invalid bare type identifier

Use an uppercase Latin identifier for object-language type syntax, \
a lowercase/Greek identifier for a Lean type variable, or \
explicit `~...` for a Lean expression."
    | _ => k T

/--
Handles:
* `~` antiquotation

* `~` 역인용
* variables

* 변수
* application

* 함수 적용
* parentheses

* 괄호
* lambda

* 람다
* substitution

* 치환
-/
def commonTmHandler
    (lang : Language)
    (elabTy : TyElab) :
    TmElabHandler :=
  fun recur k Γ free t => do
    match t with
    -- Explicit ~ antiquotation
    | `(stlcTm| ~$e:term) =>
        return ( ← elabTermEnsuringType e (mkConst lang.tmType), free)
    -- Identifier
-- 식별자
    | `(stlcTm| $id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) => do
            let e ← resolveMetaIdent lang .term (mkConst lang.tmType) id
            return (e, free)
        | some (.object, name) => do
            -- 1. Lexically bound object variable.
-- 1. 어휘적 범위에서 묶인 대상 언어 변수
            if let some binding := lookupBinding Γ name then
              addBindingInfo id binding
              return (lang.mkVar name, free)
            -- 2. Existing free object variable.
-- 2. 기존의 자유 대상 언어 변수
            if let some binding := lookupBinding free name then
              addBindingInfo id binding
              return (lang.mkVar name, free)
            -- 3. First free occurrence.
-- 3. 자유 변수의 첫 출현
            let binding ← mkSyntheticBinding lang id
            addBindingInfo id binding
            return (lang.mkVar name, binding :: free)
        | none => throwErrorAt id "\
invalid bare term identifier

Use an uppercase Latin identifier for an object-language variable, \
a lowercase/Greek identifier for a Lean term variable, or \
explicit `~...` for a Lean expression."

    -- Substitution
-- 치환
    | `(stlcTm| [$x:stlcVar := $s:stlcTm] $t:stlcTm) => do
        let x ← elabStlcVarName lang x
        let (s, free) ← recur Γ free s
        let (t, free) ← recur Γ free t
        return (← lang.mkSubst x s t, free)

    -- Application
-- 함수 적용
    | `(stlcTm| $f:stlcTm $a:stlcTm) => do
        let (f, free) ← recur Γ free f
        let (a, free) ← recur Γ free a
        return (lang.mkApp f a, free)

    -- Parentheses
-- 괄호
    | `(stlcTm| ($t:stlcTm)) =>
        recur Γ free t

    -- Lambda
-- 람다
    | `(stlcTm| λ $x:stlcVar : $T:stlcTy . $body:stlcTm) => do
        let T ← elabTy T
        let (x, Γ) ← elabStlcBinder lang Γ x
        let (body, free) ← recur Γ free body
        return (lang.mkAbs x T body, free)

    | _ => k Γ free t


abbrev CtxElab := TSyntax `stlcCtx → TermElabM (Expr × Scope)

partial def elabCtxCommon
    (lang : Language)
    (elabTy : TyElab)
    (Γ : TSyntax `stlcCtx) :
    TermElabM (Expr × Scope) := do
  match Γ with
  -- Empty object context.
-- 비어 있는 대상 언어 문맥
  | `(stlcCtx| ∅) => do
      return (← lang.mkEmptyCtx, [])
  | `(stlcCtx| $id:ident) =>
      match classifyIdent? id with
      | some (.metavar, _) =>
          return (← resolveMetaIdent lang .context lang.ctxType id, [])
      | some (.object, name) => do
          let ΓTerm : Term := ⟨id.raw⟩
          let suggestion ← `(stlcCtx| ~$ΓTerm)
          addSuggestion id { suggestion }
          throwErrorAt id m!"\
`{name}` starts with an uppercase Latin letter, so it denotes an \
object-language identifier.

Object-language context variables do not exist.
Use a lowercase/Greek Lean context variable such as `Γ`, or explicitly \
antiquote a Lean context expression using `~...`."
      | none => throwErrorAt id "invalid bare context identifier"
  -- Dynamic Lean context
-- 동적인 Lean 문맥
  | `(stlcCtx| ~$Γ:term) => do
      let Γ ← elabTermEnsuringType Γ lang.ctxType
      return (Γ, [])
  -- Static context extension
-- 정적으로 문맥 확장
  | `(stlcCtx| $x:stlcVar ↦ $T:stlcTy ; $Γ:stlcCtx) => do
      let (Γ, scope) ← elabCtxCommon lang elabTy Γ
      let T ← elabTy T
      let (x, scope) ← elabStlcBinder lang scope x
      return (← lang.mkExtendCtx Γ x T, scope)
  | _ => throwUnsupportedSyntax


def elabQuoted
    (lang : Language)
    (elabTy : TyElab)
    (elabTm : TmElab)
    (elabCtx : CtxElab)
    (q : TSyntax `stlcQuoted)
    (expectedType? : Option Expr) :
    TermElabM Expr := do

  let elabOne (q : TSyntax `stlcQuoted) : TermElabM Expr := do
    match q with
    | `(stlcQuoted| $T:stlcTy) => elabTy T
    | `(stlcQuoted| $t:stlcTm) => do
        return (← elabTm [] [] t).1
    | `(stlcQuoted| $Γ:stlcCtx) => do
        return (← elabCtx Γ).1
    | `(stlcQuoted| $Γ:stlcCtx ⊢ $t:stlcTm ⦂ $T:stlcTy) => do
        let (Γ, scope) ← elabCtx Γ
        let (t, _) ← elabTm scope [] t
        let T ← elabTy T
        lang.mkHasType Γ t T
    | _ => throwUnsupportedSyntax

  let resultType? (q : Syntax) : Option Expr :=
    if q.isOfKind ``StlcCommon.quotedTy then
      some (mkConst lang.tyType)
    else if q.isOfKind ``StlcCommon.quotedTm then
      some (mkConst lang.tmType)
    else if q.isOfKind ``StlcCommon.quotedCtx then
      some lang.ctxType
    else if q.isOfKind ``StlcCommon.quotedJudge then
      some (mkSort .zero)
    else
      none

  let kindName (stx : Syntax) : String :=
    if stx.isOfKind ``StlcCommon.quotedTy then
      "type"
    else if stx.isOfKind ``StlcCommon.quotedTm then
      "term"
    else if stx.isOfKind ``StlcCommon.quotedCtx then
      "context"
    else if stx.isOfKind ``StlcCommon.quotedJudge then
      "typing judgment"
    else
      "unknown"

  let alternatives :=
    if q.raw.isOfKind choiceKind then
      q.raw.getArgs
    else
      #[q.raw]

  let candidates ←
    match expectedType? with
    | none => pure alternatives
    | some expectedType => do
      let expectedType ← instantiateMVars expectedType
      if expectedType.hasExprMVar then
        pure alternatives
      else
        let mut res := #[]
        for alt in alternatives do
          if let some resultType := resultType? alt then
            if ← isDefEq expectedType resultType then
              res := res.push alt
        if res.isEmpty then
          throwErrorAt q m!"this STLC quotation cannot have the expected Lean type {expectedType}"
        pure res

  let test (alt : Syntax) : TermElabM Bool := do
    let s ← saveState
    try
      let result? ← commitIfNoErrors? <| elabOne ⟨alt⟩
      return result?.isSome
    finally
      s.restore (restoreInfo := true)

  let mut successes := #[]

  for alt in candidates do
    if ← test alt then
      successes := successes.push alt

  match successes with
  | #[alt] =>
      -- Unique interpretation: re-elab it.
-- 해석이 하나로 결정되었으므로 다시 정교화한다.
      elabOne ⟨alt⟩

  | #[] =>
      -- The expected type selected exactly one category.
      -- rerun to get its language-specific error.
-- 기대 타입이 구문 범주 하나를 골랐으므로 다시 실행해 해당 언어에 맞는 오류를 얻는다.
      if let #[alt] := candidates then
        discard <| elabOne ⟨alt⟩

      let kinds := candidates.toList
        |>.map kindName
        |> String.intercalate ", "

      throwErrorAt q m!"\
this STLC quotation has no valid interpretation

Tried: {kinds}

Add a Lean type annotation to select an interpretation and obtain a more specific error."

  | _ =>
      let kinds := successes.toList
        |>.map kindName
        |> String.intercalate ", "

      throwErrorAt q m!"\
ambiguous STLC quotation

This syntax has multiple valid interpretations:
  {kinds}

Add a Lean type annotation to select the intended interpretation."

end Elab

namespace Delab

open Lean PrettyPrinter Delaborator SubExpr Parenthesizer Elab

@[category_parenthesizer stlcTy]
def stlcTy.parenthesizer : CategoryParenthesizer
  | prec => do
      maybeParenthesize `stlcTy true wrapParens prec <|
        parenthesizeCategoryCore `stlcTy prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let pstx ← `(stlcTy| ($(⟨stx⟩)))
    return pstx.raw.setInfo (SourceInfo.fromRef stx)

@[category_parenthesizer stlcTm]
def stlcTm.parenthesizer : CategoryParenthesizer
  | prec => do
      maybeParenthesize `stlcTm true wrapParens prec <|
        parenthesizeCategoryCore `stlcTm prec
where
  wrapParens (stx : Syntax) : Syntax := Unhygienic.run do
    let pstx ← `(stlcTm| ($(⟨stx⟩)))
    return pstx.raw.setInfo (SourceInfo.fromRef stx)

def getTy (stx : Term) : TSyntax `stlcTy :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `(<{ $T:stlcTy }>) => return T
    | `((<{ $T:stlcTy }>)) => return T
    | `($id:ident) =>
        match classifyIdent? id with
        | some (.metavar, _) => `(stlcTy| $id:ident)
        | _ => `(stlcTy| ~$stx)
    | _ => `(stlcTy| ~$stx)

def getTm (stx : Term) : TSyntax `stlcTm :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `(<{ $t:stlcTm }>) => return t
    | `((<{ $t:stlcTm }>)) => return t
    | `($id:ident) =>
      match classifyIdent? id with
      | some (.metavar, _) => `(stlcTm| $id:ident)
      | _ => `(stlcTm| ~$stx)
    | _ => `(stlcTm| ~$stx)

def getVar (stx : Term) : TSyntax `stlcVar :=
  withSourceInfoOf (canonical := false) stx <| Unhygienic.run do
    match stx with
    | `($s:str) =>
        let id := mkObjectIdentFrom stx s.getString
        match classifyIdent? id with
        | some (.object, _) => `(stlcVar| $id:ident)
        | _ => `(stlcVar| ~$s)
    | _ => `(stlcVar| ~$stx)

/-- Each language provides its `reserved` identifiers (to not be printed as ordinary variables) -/
-- 각 언어는 일반 변수처럼 출력하면 안 되는 식별자를 `reserved`로 제공한다.
def unexpandVar (reserved : String → Bool) (varCtor : Name) : Unexpander
  | stx@`($_ $s:str) => do
      let name := s.getString
      let id := mkObjectIdentFrom stx name
      match classifyIdent? id, !reserved name with
      | some (.object, _), true =>
          let t ← `(stlcTm| $id:ident)
          `(<{ $t:stlcTm }>)
      | _, _ => pure <| Unhygienic.run do
          let var : Term := mkIdentFrom stx varCtor
          return (← `($var $s)).raw
  | _ => throw ()

def delabVar (varCtor : Name) : Delab :=
  whenPPOption getPPNotation do
    let e ← getExpr
    guard <| e.isAppOfArity varCtor 1
    match e.appArg! with
    | .lit (.strVal _) => failure
    | _ => do
        let var : Term := mkIdent varCtor
        `($var $(← withAppArg delab))

def unexpandArrow : Unexpander
  | `($_ $A $B) => do
      let T ← `(stlcTy| $(getTy A) → $(getTy B))
      let q ← `(stlcQuoted| $T:stlcTy)
      `(<{ $q:stlcQuoted }>)
  | _ => throw ()

def unexpandApp : Unexpander
  | `($_ $f $a) => do
      let t ← `(stlcTm| $(getTm f) $(getTm a))
      let q ← `(stlcQuoted| $t:stlcTm)
      `(<{ $q:stlcQuoted }>)
  | _ => throw ()

def unexpandAbs : Unexpander
  | `($_ $x $T $t) => `(<{ λ $(getVar x) : $(getTy T) . $(getTm t) }>)
  | _ => throw ()

def unexpandSubst : Unexpander
  | `($_ $x $s $t) => `(<{ [$(getVar x) := $(getTm s)] $(getTm t) }>)
  | _ => throw ()

partial def unexpandCtx :
    Term → UnexpandM (TSyntax `stlcCtx)
  | `(∅) => `(stlcCtx| ∅)
  | `($x:str →ₚ $T) => do unexpandCtx (← `($x →ₚ $T ; ∅))
  | `($x:str →ₚ $T ; $Γ) => do
      let Γ' ← unexpandCtx Γ
      let x' := getVar x
      let T' := getTy T
      `(stlcCtx| $x':stlcVar ↦ $T':stlcTy ; $Γ':stlcCtx)
  | `($Γ:ident) => `(stlcCtx| $Γ:ident)
  | Γ => `(stlcCtx| ~$Γ)

def unexpandHasType : Unexpander
  | `($_ $Γ $t $T) => do
      let Γ' ← unexpandCtx Γ
      let t' := getTm t
      let T' := getTy T
      `(<{ $Γ':stlcCtx ⊢ $t':stlcTm ⦂ $T':stlcTy }>)
  | _ => throw ()

end Delab

end StlcCommon
