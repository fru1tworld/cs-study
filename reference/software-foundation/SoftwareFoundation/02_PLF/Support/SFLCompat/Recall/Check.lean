-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

-- For testing cases in this file
-- 이 파일 안의 경우들을 테스트하기 위한 부분이다.
meta import all Init.Prelude
public meta import SoftwareFoundation.«02_PLF».Support.SFLCompat.Recall.Common

/-!
# Recall, checked by elaboration

# 정교화로 확인하는 선언의 재제시

`sf_recall` lets a chapter restate a definition from earlier in the
development while the build checks that the restatement means the same
thing. The restated declaration is elaborated for real, inside a hidden
namespace, and compared with the original up to definitional equality; the
temporary declaration is then rolled back.

`sf_recall`을 사용하면 장에서 앞서 정의한 내용을 다시 적을 수 있고, 빌드 때 원래 선언과 뜻이
같은지 확인한다. 재제시한 선언을 숨겨진 네임스페이스에서 실제로 정교화해 원래 선언과 정의적으로
동등한지 비교한 다음 임시 선언을 되돌린다.

Two forms:

두 가지 형식이 있다.

```
sf_recall
  def twice (f : Nat → Nat) (n : Nat) : Nat := f <| f n

sf_recall statement twice_id : twice id 3 = 3
```

What is compared:

비교 대상은 다음과 같다.

* types, always;

* 타입은 항상 비교한다.
* a `def`'s value, safety, and abbreviation status;

* `def`에서는 값, 안전성, 약어 여부를 비교한다.
* an inductive's constructors, one by one (names, parameter and index

* 귀납 타입은 생성자를 하나씩 비교한다. 이름, 매개변수와 인덱스의
  counts, and each constructor's type);

개수, 각 생성자의 타입을 확인한다.
* a structure's fields, field defaults, and type-class registration;

* 구조체에서는 필드, 필드 기본값, 타입 클래스 등록 여부를 비교한다.
* a theorem's statement, never its proof.

* 정리에서는 진술만 비교하고 증명은 비교하지 않는다.

So a recalled definition may be reformatted or rephrased into something
definitionally equal, and a theorem may be reproved differently or, with
the `statement` form, restated without any proof. The command is global and
available wherever this module is imported.

따라서 정의를 다시 제시할 때 형식을 고치거나 정의적으로 동등하게 바꾸어 쓸 수 있다. 정리는 다른
방식으로 증명해도 되고, `statement` 형식으로 증명 없이 명제만 다시 적어도 된다. 이 명령은
전역이므로 이 모듈을 import한 곳에서 사용할 수 있다.
-/


namespace SFLCompat.Recall.Check

open Lean Elab Command Meta

meta section

structure DeclId where
  /-- This could be a private name. -/
-- 비공개 이름일 수도 있다.
  actual : Name
  display : Name

def DeclId.ofActual (actual : Name) : DeclId :=
  { actual, display := privateToUserName actual }

/-- Look up the actual name in temp elaboration namespace -/
-- 임시 정교화 네임스페이스에서 실제 이름을 찾는다.
def tempDeclId (userName : Name) : CommandElabM DeclId := do
  let env ← getEnv
  let privateName := mkPrivateName env userName
  let actual ←
    if env.contains privateName then pure privateName
    else if env.contains userName then pure userName
    else throwError "the re-elaborated declaration '{userName}' was not found"
  return .ofActual actual

def renameBackName (chk orig n : Name) : Name :=
  if chk.isPrefixOf n then n.replacePrefix chk orig
  else
    let chk := privateToUserName chk
    if chk.isPrefixOf n then n.replacePrefix chk orig else n

/--
Replaces the name prefix `chk` with `orig` in every constant that `e`
mentions: `chk` itself becomes `orig`, and a longer name such as a hidden
constructor `chk.mk` becomes `orig.mk`. Constructor types mention the
hidden inductive type's name in argument and resulting positions, so this
rewrite is what makes a re-elaborated declaration comparable with the
original.

`e`가 참조하는 모든 상수의 이름 접두사 `chk`를 `orig`로 바꾼다. `chk` 자체는 `orig`가 되고
숨겨진 생성자 `chk.mk` 같은 긴 이름은 `orig.mk`가 된다. 생성자의 인자 타입과 결과 타입에 숨겨진
귀납 타입 이름이 나타나므로, 이 치환을 해야 재정교화한 선언을 원래 선언과 비교할 수 있다.
-/
def renameBack (chk orig : DeclId) (e : Expr) : Expr :=
  e.replace fun
    | .const n us =>
      let n' := renameBackName chk.actual orig.actual n
      if n == n' then none else some (.const n' us)
    | _ => none

/--
Applies `renameBack` to the expressions recorded in an info tree. The info
recorded while elaborating the hidden copy mentions the hidden constants,
so hovers over a recalled declaration would otherwise display the hidden
names; rewriting before the trees are stored makes them display the
originals, which also exist after the hidden copy is rolled back.

정보 트리에 기록된 식들에 `renameBack`을 적용한다. 숨겨진 복사본을 정교화할 때 기록한 정보는
숨겨진 상수들을 가리킨다. 트리를 저장하기 전에 이를 바꾸면 커서를 올렸을 때 복사본이 없어져도
남아 있는 원래 선언의 이름이 표시된다.
-/
partial def renameBackInfoTree (chk orig : DeclId) (t : InfoTree) : InfoTree :=
  match t with
  | .context (.parentDeclCtx n) t' =>
    .context (.parentDeclCtx (renameBackName chk.actual orig.actual n))
      (renameBackInfoTree chk orig t')
  | .context ctx t' => .context ctx (renameBackInfoTree chk orig t')
  | .node i children =>
    let i := match i with
      | .ofTermInfo ti => .ofTermInfo (reTerm ti)
      | .ofDelabTermInfo dti => .ofDelabTermInfo { dti with toTermInfo := reTerm dti.toTermInfo }
      | other => other
    .node i (children.map (renameBackInfoTree chk orig))
  | .hole m => .hole m
where
  reTerm (ti : TermInfo) : TermInfo :=
    { ti with
      expr := renameBack chk orig ti.expr
      expectedType? := ti.expectedType?.map (renameBack chk orig) }

/-- A specialization of universe parameters to a declaration.
  It stores level parameters of a `ConstantInfo` and mvars created from these parameters.

선언에 맞춰 우주 매개변수를 구체화한다. `ConstantInfo`의 레벨 매개변수들과 그 매개변수에서
생성한 메타변수들을 저장한다.
-/
abbrev Specialization := List Name × List Level

def renameBackS (specialization? : Option Specialization)
    (chk orig : DeclId) (e : Expr) : Expr :=
  match specialization? with
  | none => renameBack chk orig e
  | some (_params, levels) =>
    e.replace fun
      | .const n _ =>
        let n' := renameBackName chk.actual orig.actual n
        if n == n' then none else some <| .const n' levels
      | _ => none

def levelsFor (specialization : Specialization) (info : ConstantInfo) :
    TermElabM (List Level) :=
  let (params, levels) := specialization
  info.levelParams.mapM fun param =>
    match params.findIdx? (· == param) with
    | some index => pure levels[index]!
    | none => throwError
      "universe parameter '{param}' of '{info.name}' is not a parameter of the recalled declaration"

/--
Checks that the types of the original constant `x` and its re-elaborated
counterpart `chk` agree, definitionally. The restated type is first
rewritten by `renameBack renChk renOrig`; the defaults compare a
declaration against its own hidden copy, and the constructor check
overrides them with the enclosing inductive types, whose names the
constructor types mention. The restatement's universe parameters are
instantiated with the original's.

원래 상수 `x`와 다시 정교화한 `chk`의 타입이 정의적으로 같은지 확인한다. 먼저
`renameBack renChk renOrig`로 다시 쓴 타입을 비교한다. 기본값은 원래 선언과 숨겨진 복사본을
비교하고, 생성자를 확인할 때는 생성자 타입이 참조하는 상위 귀납 타입의 이름을 대신 사용한다.
재제시한 선언의 우주 매개변수에는 원본의 매개변수를 대입한다.
-/
def checkTypesMatch (x chk : DeclId) (ref : Syntax)
    (specialization? : Option Specialization)
    (renChk : DeclId := chk) (renOrig : DeclId := x) (hint : MessageData := .nil) :
    TermElabM Unit := do
  let origInfo ← getConstInfo x.actual
  let chkInfo ← getConstInfo chk.actual
  if specialization?.isNone then
    -- no specialization, do strict check first
-- 구체화하지 않고 먼저 엄격히 비교한다.
    unless origInfo.levelParams.length == chkInfo.levelParams.length do
      throwErrorAt ref (m!"universe parameters of '{x.display}' do not match" ++ hint)
  let origType ← match specialization? with
    | none => pure origInfo.type
    | some s => origInfo.instantiateTypeLevelParams <$> levelsFor s origInfo
  let chkType := match specialization? with
    | none => (renameBackS specialization? renChk renOrig chkInfo.type).instantiateLevelParams
        chkInfo.levelParams (origInfo.levelParams.map .param)
    | some _ => renameBackS specialization? renChk renOrig chkInfo.type
  unless ← isDefEq chkType origType do
    throwErrorAt ref
      (m!"the statement of '{x.display}' does not match.\n\
          Original:{indentD origInfo.type}\nRestated:{indentD chkType}" ++ hint)

/--
All constructor syntax nodes of a command, in source order: an inductive
type's `| name : ...` alternatives and a structure's `name ::` header.

명령의 모든 생성자 구문 노드를 소스 순서대로 나열한다. 귀납 타입의 `| name : ...` 분기와
구조체의 `name ::` 헤더가 이에 해당한다.
-/
partial def ctorStxs (stx : Syntax) : Array Syntax :=
  let inner := stx.getArgs.flatMap ctorStxs
  if stx.isOfKind ``Lean.Parser.Command.ctor
      || stx.isOfKind ``Lean.Parser.Command.structCtor then
    #[stx] ++ inner
  else inner

/-- Does the syntax contain a doc comment? -/
-- 구문에 문서 주석이 들어 있는가?
def hasDocComment (stx : Syntax) : Bool :=
  (stx.find? (·.isOfKind ``Lean.Parser.Command.docComment)).isSome

/--
Suggestions localized to a mismatched constructor, returned as a pair of
hints for name errors and for type errors. An inductive type's `| name : ...` alternative is replaced
with the original constructor's own source. A structure's `name ::` header
can carry a name fix but not a field fix, so its type errors keep `outer`,
the suggestion that replaces the whole restatement. A constructor without
syntax also falls back to `outer`.

일치하지 않는 생성자에 한정한 수정 제안을 이름 오류용과 타입 오류용 힌트 쌍으로 반환한다. 귀납
타입의 `| name : ...` 분기는 원본 생성자 자체의 소스로 바꾼다. 구조체의 `name ::` 헤더에서는
이름만 고칠 수 있고 필드는 고칠 수 없으므로 타입 오류에는 재제시 전체를 바꾸는 `outer` 제안을
유지한다. 생성자 구문이 없는 경우에도 `outer`를 사용한다.
-/
def ctorHints (ctorRef : Syntax) (origCtor origShort : Name) (outer : MessageData) :
    TermElabM (MessageData × MessageData) := do
  try
    if ctorRef.isOfKind ``Lean.Parser.Command.ctor then
      let origSrc := dedent (← sourceOf origCtor)
      -- A restatement without a doc comment gets a suggestion without one;
      -- the meaning check does not compare documentation.
-- 재제시에 문서 주석이 없으면 제안에도 문서 주석을 넣지 않는다. 의미 검사에서는 문서를 비교하지
-- 않는다.
      let origSrc := if hasDocComment ctorRef then origSrc
        else stripLeadingComments origSrc
      let restatedSrc ← sourceOfSyntax ctorRef
      let h ← replaceWithOriginalHint ctorRef origSrc restatedSrc
      return (h, h)
    if ctorRef.isOfKind ``Lean.Parser.Command.structCtor then
      let restatedSrc ← sourceOfSyntax ctorRef
      let h ← replaceWithOriginalHint ctorRef s!"{origShort} ::" restatedSrc
      return (h, outer)
    return (outer, outer)
  catch _ => return (outer, outer)

/--
Checks a re-elaborated declaration against the original, definitionally.
Errors point at `ref`, the restated command, except for constructor
mismatches, which point at the offending constructor within it.

다시 정교화한 선언이 원본과 정의적으로 같은지 확인한다. 오류는 다시 적은 명령인 `ref`에
표시하되, 생성자가 일치하지 않으면 해당 생성자를 가리킨다.
-/
def checkMatchCore (x chk : DeclId) (ref : Syntax)
    (specialization? : Option (List Name × List Level))
    (hint : MessageData := .nil) : TermElabM Unit := do
  checkTypesMatch x chk ref specialization? (hint := hint)
  let origInfo ← getConstInfo x.actual
  let chkInfo ← getConstInfo chk.actual
  match origInfo, chkInfo with
  | .defnInfo orig, .defnInfo restated =>
    let origVal ← match specialization? with
      | none => pure orig.value
      | some s => origInfo.instantiateValueLevelParams! <$> levelsFor s origInfo
    let chkVal := match specialization? with
      | none => (renameBackS specialization? chk x restated.value).instantiateLevelParams
          restated.levelParams (orig.levelParams.map .param)
      | some _ => renameBackS specialization? chk x restated.value
    unless ← isDefEq chkVal origVal do
      throwErrorAt ref
        (m!"the value of '{x.display}' does not match.\n\
            Original:{indentD orig.value}\nRestated:{indentD chkVal}" ++ hint)
  | .inductInfo orig, .inductInfo restated =>
    unless orig.numParams == restated.numParams && orig.numIndices == restated.numIndices do
      throwErrorAt ref (m!"parameters or indices of '{x.display}' do not match" ++ hint)
    unless orig.ctors.length == restated.ctors.length do
      throwErrorAt ref
        (m!"'{x.display}' has {orig.ctors.length} constructors, \
            the restatement has {restated.ctors.length}" ++ hint)
    -- A `structure` that writes no `name ::` header has a constructor
    -- without syntax; the whole command remains the fallback position.
-- `structure`에 `name ::` 헤더를 쓰지 않으면 생성자 구문이 따로 없으므로 명령 전체가 기본 오류
-- 위치다.
    let ctorRefs := ctorStxs ref
    let mut i := 0
    for origCtorActual in orig.ctors, chkCtorActual in restated.ctors do
      let origCtor := DeclId.ofActual origCtorActual
      let chkCtor := DeclId.ofActual chkCtorActual
      let ctorRef := ctorRefs[i]?.getD ref
      let origShort := origCtor.actual.replacePrefix x.actual .anonymous
      let (nameHint, typeHint) ← ctorHints ctorRef origCtor.actual origShort hint
      let renamedChkCtor := DeclId.ofActual <|
        chkCtor.actual.replacePrefix chk.actual x.actual
      unless origCtor.actual == renamedChkCtor.actual do
        throwErrorAt ctorRef
          (m!"constructor '{renamedChkCtor.display}' does not match \
              '{origCtor.display}'" ++ nameHint)
      checkTypesMatch origCtor chkCtor ctorRef specialization?
        (renChk := chk) (renOrig := x) (hint := typeHint)
      i := i + 1
    -- A structure's field names are part of its interface, and the
    -- constructor's type does not record them, so they are compared
    -- through the environment's structure information.
-- 구조체의 필드 이름은 인터페이스의 일부지만 생성자의 타입에는 기록되지 않는다. 따라서 환경에
-- 저장된 구조체 정보에서 비교한다.
    let env ← getEnv
    match getStructureInfo? env x.actual, getStructureInfo? env chk.actual with
    | some origSi, some chkSi =>
      let origFields := origSi.fieldNames.map DeclId.ofActual
      let chkFields := chkSi.fieldNames.map DeclId.ofActual
      unless origFields.map (·.actual) == chkFields.map (·.actual) do
        throwErrorAt ref
          (m!"the fields of '{x.display}' do not match.\n\
              Original:{indentD (toMessageData (origFields.map (·.display)).toList)}\n\
              Restated:{indentD (toMessageData (chkFields.map (·.display)).toList)}" ++ hint)
      unless getOutParamPositions? env x.actual == getOutParamPositions? env chk.actual
          && getOutLevelParamPositions? env x.actual == getOutLevelParamPositions? env chk.actual do
        throwErrorAt ref (m!"the type-class metadata of '{x.display}' does not match" ++ hint)
    | some _, none =>
      throwErrorAt ref (m!"'{x.display}' is a structure, but the restatement is not" ++ hint)
    | none, some _ =>
      throwErrorAt ref (m!"'{x.display}' is not a structure, but the restatement is one" ++ hint)
    | none, none => pure ()
  -- A theorem's proof is not compared; restating it as a `def` is also
  -- accepted, since only the statement matters.
-- 정리의 증명은 비교하지 않는다. 진술만 중요하므로 정리를 `def`로 다시 제시하는 것도 허용한다.
  | .thmInfo _, .thmInfo _ => pure ()
  | .thmInfo _, .defnInfo _ => pure ()
  | .axiomInfo _, .axiomInfo _ => pure ()
  | .opaqueInfo _, .opaqueInfo _ => pure ()
  | _, _ =>
    throwErrorAt ref
      (m!"'{x.display}' and its restatement are different kinds of declaration" ++ hint)

/--
Run `checkpointDefEq` in `TermElabM`.
Note: this is only for universe level constraints solving in `isDefEq` and
has nothing to do with the elaborator.

`TermElabM`에서 `checkpointDefEq`를 실행한다. 이는 `isDefEq`의 우주 레벨 제약을 풀기 위한 것이며
정교화기 자체와는 관계없다.
-/
def checkpointDefEq' (action : TermElabM Bool) : TermElabM Bool :=
  controlAt MetaM fun runInBase =>
    checkpointDefEq (mayPostpone := false) (runInBase action)

def checkMatch (x chk : DeclId) (ref : Syntax)
    (strictUniverse : Bool) (hint : MessageData := .nil) : TermElabM Unit := do
  let origInfo ← getConstInfo x.actual
  let chkInfo ← getConstInfo chk.actual
  if origInfo.levelParams.length == chkInfo.levelParams.length then
    -- if the definition being to check has exactly the same number of the parameters,
    -- treat it as no specialization in checking
-- 검사할 정의의 매개변수 개수가 정확히 같으면 구체화하지 않은 것으로 취급한다.
    checkMatchCore x chk ref none hint
  else if !strictUniverse && !origInfo.levelParams.isEmpty && chkInfo.levelParams.isEmpty then
    -- if all parameters have been specified (monomorphic), do check with specialization
-- 매개변수가 모두 지정되어 단형인 경우에는 구체화한 상태로 검사한다.
    let succeeded ← checkpointDefEq' do
      let levels ← mkFreshLevelMVarsFor origInfo
      checkMatchCore x chk ref (some (origInfo.levelParams, levels)) hint
      pure true
    unless succeeded do
      throwErrorAt ref (m!"the statement of '{x.display}' does not match" ++ hint)
  else
    throwErrorAt ref (m!"universe parameters of '{x.display}' do not match" ++ hint)


/--
`sf_recall` restates a definition from earlier in the development and checks
that the restatement means the same thing. `sf_recall statement x : T` checks
that `T` matches the statement of the theorem `x`.

`sf_recall`은 앞서 내린 정의를 다시 적고 의미가 같은지 검사한다. `sf_recall statement x : T`는
`T`가 정리 `x`의 진술과 일치하는지 검사한다.
-/
syntax (name := recallChk) "sf_recall " command : command

@[inherit_doc recallChk]
syntax (name := recallChkStrict) "sf_recall" " +" noWs &"strictUniverse" ppSpace command : command

@[inherit_doc recallChk]
syntax (name := recallChkStmt) "sf_recall " &"statement " ident " : " term : command


def elabRecallCommand (cmd : Syntax) (strictUniverse : Bool) : CommandElabM Unit := do
  let decl ← declaredName cmd
  let xActual ← liftCoreM <| withoutExporting <|
    realizeGlobalConstNoOverloadWithInfo decl.ident
  let x := DeclId.ofActual xActual
  -- The restatement elaborates unchanged inside a fresh hidden namespace:
  -- self-references (an inductive's own name in its constructor types, in
  -- resulting-type position included) resolve to the hidden copy, and
  -- every other name resolves as it would at the recall site. The
  -- namespace comes from the name generator: `_uniq` names cannot be
  -- written in source, so it is collision-free. `mkFreshId` itself returns
  -- a name whose last component is a `Name.num`, not a `Name.str`; appended
  -- onto `currNamespace` as-is, that trailing numeral breaks
  -- `Lean.ResolveName.resolveUsingNamespace`, which only walks up an
  -- enclosing-namespace chain built of `Name.str` components. The symptom
  -- is silent: an unqualified name inside the restatement that should
  -- resolve through the enclosing namespace instead falls through to a
  -- same-named root declaration, if one exists (e.g. `Nat` resolving to
  -- `_root_.Nat` instead of the local shadowing type). Converting the
  -- fresh id to a single `Name.str` component keeps it collision-free
  -- (its rendered form still can't be written in source) while keeping the
  -- namespace chain walkable, and `renameBack`/the constructor comparison
  -- only rely on structural prefix matching, which is unaffected.
-- 새로 만든 숨겨진 네임스페이스에서 재제시한 선언을 그대로 정교화한다. 생성자 타입의 인자나
-- 결과에서 귀납 타입 자신의 이름을 참조하면 숨겨진 복사본으로 해석되고, 다른 이름은 재제시 위치의
-- 문맥을 따른다. 이름 생성기에서 얻은 `_uniq` 이름은 소스에서 직접 쓸 수 없으므로 충돌하지 않는다.
-- 다만 `mkFreshId`가 반환하는 이름의 마지막 구성 요소는 `Name.str`이 아니라 `Name.num`이다. 이를
-- `currNamespace`에 그대로 붙이면 `Name.str`로 구성된 상위 네임스페이스만 따라가는
-- `Lean.ResolveName.resolveUsingNamespace`가 제대로 작동하지 않는다. 오류 표시 없이 한정되지 않은
-- 이름이 같은 이름의 루트 선언으로 해석될 수 있다. 예를 들어 지역에서 다시 정의한 `Nat` 대신
-- `_root_.Nat`을 참조한다. 새 ID를 `Name.str` 하나로 변환하면 여전히 소스에서 직접 표기할 수 없어
-- 충돌하지 않으면서도 상위 네임스페이스를 따라갈 수 있다. `renameBack`과 생성자 비교는 구조적인
-- 접두사 일치만 보므로 영향이 없다.
  let ns := Name.mkStr1 (← liftCoreM (mkFreshId : CoreM Name)).toString
  -- Any mismatch gets a clickable fix: replace the restatement with the
  -- original's source text, indented like the restatement. The helpers
  -- for recovering and re-indenting source are shared with the
  -- byte-for-byte variant.
  -- A failed hint must not fail the check: not every constant has a
  -- declaration range or sources on the search path.
-- 불일치가 있으면 재제시한 내용을 원본 소스로 바꾸는 클릭 가능한 수정을 제안한다. 들여쓰기는
-- 재제시에 맞추며, 소스를 복원하고 들여쓰기를 조정하는 도우미는 바이트 단위 비교에서도 함께 쓴다.
-- 모든 상수에 선언 범위가 있거나 검색 경로에 원본이 있는 것은 아니므로 힌트 생성이 실패해도 검사
-- 자체를 실패시켜서는 안 된다.
  let hint ←
    try
      let original := dedent (← sourceOf x.actual)
      let original := if hasDocComment cmd then original
        else stripLeadingComments original
      let restated ← sourceOfSyntax cmd
      liftCoreM <| replaceWithOriginalHint cmd original restated
    catch _ => pure .nil
  let envBefore ← getEnv
  try
    let chk ← withScope (fun sc => { sc with currNamespace := sc.currNamespace ++ ns }) do
      let saved ← getResetInfoTrees
      try
        elabCommand cmd
        -- this could be a private name
-- 비공개 이름일 수도 있다.
        let userName := (← getScope).currNamespace ++ decl.written
        let chk ← tempDeclId userName
        let inner ← getResetInfoTrees
        modifyInfoState fun s => { s with trees := saved ++ inner.map (renameBackInfoTree chk x) }
        return chk
      catch e =>
        let inner ← getResetInfoTrees
        modifyInfoState fun s => { s with trees := saved ++ inner }
        throw e
    runTermElabM fun _ => checkMatch x chk cmd strictUniverse (hint := hint)
  finally
    setEnv envBefore

def elabRecallStatement (ident stmt : Syntax) : CommandElabM Unit := do
  let xActual ← liftCoreM <| withoutExporting <|
    realizeGlobalConstNoOverloadWithInfo ident
  let x := DeclId.ofActual xActual
  addConstInfo ident x.actual
  let region := mkNullNode #[ident, stmt]
  let restated ← sourceOfSyntax region
  runTermElabM fun _ => do
    -- The suggestion restates the original's type as the pretty-printer
    -- renders it. The statement cannot be carved out of the original's
    -- source, since finding its boundary would require parsing the
    -- source in the elaboration context of its declaration site.
-- 제안은 원래 타입을 출력기가 표시하는 대로 다시 적는다. 진술이 어디서 끝나는지 찾으려면 원래 선언
-- 위치의 정교화 문맥에서 소스를 파싱해야 하므로 원본에서 진술 부분만 잘라 쓸 수는 없다.
    let hint ←
      try
        let origInfo ← getConstInfo x.actual
        let printed ← ppExpr origInfo.type
        replaceWithOriginalHint region
          s!"{ident.getId} : {printed}" restated
      catch _ => pure .nil
    let t ← Term.elabType stmt
    Term.synthesizeSyntheticMVarsNoPostponing
    let t ← instantiateMVars (← Term.levelMVarToParam t)
    let origInfo ← getConstInfo x.actual
    let stParams := (collectLevelParams {} t).params
    unless stParams.size == origInfo.levelParams.length do
      throwErrorAt stmt (m!"universe parameters of '{x.display}' do not match" ++ hint)
    let t := t.instantiateLevelParams stParams.toList
      (origInfo.levelParams.map .param)
    unless ← isDefEq t origInfo.type do
      throwErrorAt stmt
        (m!"the restated statement of '{x.display}' does not match.\n\
            Original:{indentD origInfo.type}\nRestated:{indentD t}" ++ hint)


elab_rules : command
  | `(sf_recall $cmd:command) => elabRecallCommand cmd false
  | `(sf_recall +strictUniverse $cmd:command) => elabRecallCommand cmd true
  | `(sf_recall statement $ident:ident : $stmt:term) => elabRecallStatement ident stmt

end
namespace Tests

sf_recall
  inductive Nat where
  | zero
  | succ (n : Nat) : Nat

-- A constructor mismatch is reported at the offending constructor, not at
-- the whole restatement.
-- 생성자가 일치하지 않으면 재제시한 선언 전체가 아니라 문제가 된 생성자의 위치에 오류를 표시한다.
/--
@ +4:2...26
error: the statement of 'Nat.succ' does not match.
Original:
  Nat → Nat
Restated:
  Nat → Nat → Nat

Hint: Replace the restatement with the original:
  | succ (̲n̲ ̲: N̲a̲t̲)̲ ̲:̲ ̲Nat ̵→̵ ̵N̵a̵t̵ ̵→̵ ̵N̵a̵t̵
-/
#guard_msgs (positions := true) in
sf_recall
  inductive Nat where
  | zero
  | succ : Nat → Nat → Nat

inductive Palette where
  | red | green | blue

def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)

theorem twice_id : twice id 3 = 3 := by rfl

sf_recall
  inductive Palette where
    | red | green | blue

-- A misnamed constructor's suggestion replaces just that constructor.
-- 생성자 이름이 잘못되면 제안된 수정은 그 생성자만 바꾼다.
/--
@ +3:18...24
error: constructor 'SFLCompat.Recall.Check.Tests.Palette.blau' does not match 'SFLCompat.Recall.Check.Tests.Palette.blue'

Hint: Replace the restatement with the original:
  | b̵l̵a̵u̵b̲l̲u̲e̲
-/
#guard_msgs (positions := true) in
sf_recall
  inductive Palette where
    | red | green | blau

-- Definitionally equal reformulations are accepted.
-- 정의적으로 동등하게 다시 쓴 선언은 허용한다.
sf_recall
  def twice (f : Nat → Nat) (n : Nat) : Nat := f <| f n

sf_recall statement twice_id : twice id 3 = 3

-- Imported names can be recalled too.
-- import한 이름도 다시 제시할 수 있다.
sf_recall statement Nat.add_comm : ∀ (n m : Nat), n + m = m + n

-- The statement form counts universe parameters: a placeholder universe
-- becomes a parameter and matches, and a fixed universe is rejected.
-- 진술 형식에서는 우주 매개변수의 개수도 확인한다. 자리표시자 우주는 매개변수가 되어 일치하지만
-- 고정된 우주는 거부한다.
theorem poly_refl.{u} : ∀ {α : Sort u} (a : α), a = a := fun _ => by rfl

sf_recall statement poly_refl : ∀ {α : Sort _} (a : α), a = a

/--
error: universe parameters of 'SFLCompat.Recall.Check.Tests.poly_refl' do not match

Hint: Replace the restatement with the original:
  poly_refl : ∀ {α : T̵y̵p̵e̵}̵S̲o̲r̲t̲ ̲u̲}̲ (a : α), a = a
-/
#guard_msgs in
sf_recall statement poly_refl : ∀ {α : Type} (a : α), a = a

-- A standard library structure with the default constructor name.
-- 기본 생성자 이름을 쓰는 표준 라이브러리 구조체다.
sf_recall
  structure Prod (α : Type u) (β : Type v) where
    fst : α
    snd : β

-- A standard library structure with a custom constructor name.
-- 직접 지정한 생성자 이름을 쓰는 표준 라이브러리 구조체다.
sf_recall
  structure ULift.{r, s} (α : Type s) : Type (max s r) where
    up ::
    down : α

-- A wrong constructor name written as a `name ::` header is reported at
-- that header.
-- `name ::` 헤더의 생성자 이름이 잘못되면 해당 헤더에 오류를 표시한다.
/--
@ +3:4...13
error: constructor 'ULift.uuuppp' does not match 'ULift.up'

Hint: Replace the restatement with the original:
  u̵u̵u̵p̵p̵p̵u̲p̲ ::
-/
#guard_msgs (positions := true) in
sf_recall
  structure ULift.{r, s} (α : Type s) : Type (max s r) where
    uuuppp ::
    down : α

-- A renamed field is rejected: the constructor's type does not change,
-- but the projections readers use would.
-- 필드 이름을 바꾸면 거부한다. 생성자의 타입은 바뀌지 않아도 독자가 사용할 필드 사영이 달라지기
-- 때문이다.
/--
error: the fields of 'Prod' do not match.
Original:
  [fst, snd]
Restated:
  [fst, other]

Hint: Replace the restatement with the original:
  s̵t̵r̵u̵c̵t̵u̵r̵e̵ ̵P̵r̵o̵d̵ ̵(̵α̵ ̵:̵ ̵T̵y̵p̵e̵ ̵u̵)̵ ̵(̵β̵ ̵:̵ ̵T̵y̵p̵e̵ ̵v̵)̵ ̵w̵h̵e̵r̵e̵
  ̵ ̵ ̵ ̵ ̵f̵s̵t̵ ̵:̵ ̵α̵
  ̵ ̵ ̵ ̵ ̵o̵t̵h̵e̵r̵ ̵:̵ ̵β̵s̲t̲r̲u̲c̲t̲u̲r̲e̲ ̲P̲r̲o̲d̲ ̲(̲α̲ ̲:̲ ̲T̲y̲p̲e̲ ̲u̲)̲ ̲(̲β̲ ̲:̲ ̲T̲y̲p̲e̲ ̲v̲)̲ ̲w̲h̲e̲r̲e̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲/̲-̲-̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲C̲o̲n̲s̲t̲r̲u̲c̲t̲s̲ ̲a̲ ̲p̲a̲i̲r̲.̲ ̲T̲h̲i̲s̲ ̲i̲s̲ ̲u̲s̲u̲a̲l̲l̲y̲ ̲w̲r̲i̲t̲t̲e̲n̲ ̲`̲(̲x̲,̲ ̲y̲)̲`̲ ̲i̲n̲s̲t̲e̲a̲d̲ ̲o̲f̲ ̲`̲P̲r̲o̲d̲.̲m̲k̲ ̲x̲ ̲y̲`̲.̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲-̲/̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲m̲k̲ ̲:̲:̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲/̲-̲-̲ ̲T̲h̲e̲ ̲f̲i̲r̲s̲t̲ ̲e̲l̲e̲m̲e̲n̲t̲ ̲o̲f̲ ̲a̲ ̲p̲a̲i̲r̲.̲ ̲-̲/̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲f̲s̲t̲ ̲:̲ ̲α̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲/̲-̲-̲ ̲T̲h̲e̲ ̲s̲e̲c̲o̲n̲d̲ ̲e̲l̲e̲m̲e̲n̲t̲ ̲o̲f̲ ̲a̲ ̲p̲a̲i̲r̲.̲ ̲-̲/̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲s̲n̲d̲ ̲:̲ ̲β̲
-/
#guard_msgs in
sf_recall
  structure Prod (α : Type u) (β : Type v) where
    fst : α
    other : β

-- Restating it with the default constructor name is rejected. A structure
-- has no constructor syntax node, so the error is on the whole command.
-- 기본 생성자 이름으로 다시 제시하면 거부한다. 구조체에 생성자 구문 노드가 없으므로 명령 전체에
-- 오류를 표시한다.
/--
error: constructor 'ULift.mk' does not match 'ULift.up'

Hint: Replace the restatement with the original:
  s̵t̵r̵u̵c̵t̵u̵r̵e̵ ̵U̵L̵i̵f̵t̵.̵{̵r̵,̵ ̵s̵}̵ ̵(̵α̵ ̵:̵ ̵T̵y̵p̵e̵ ̵s̵)̵ ̵:̵ ̵T̵y̵p̵e̵ ̵(̵m̵a̵x̵ ̵s̵ ̵r̵)̵ ̵w̵h̵e̵r̵e̵
  ̵ ̵ ̵ ̵ ̵d̵o̵w̵n̵ ̵:̵ ̵α̵s̲t̲r̲u̲c̲t̲u̲r̲e̲ ̲U̲L̲i̲f̲t̲.̲{̲r̲,̲ ̲s̲}̲ ̲(̲α̲ ̲:̲ ̲T̲y̲p̲e̲ ̲s̲)̲ ̲:̲ ̲T̲y̲p̲e̲ ̲(̲m̲a̲x̲ ̲s̲ ̲r̲)̲ ̲w̲h̲e̲r̲e̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲/̲-̲-̲ ̲W̲r̲a̲p̲s̲ ̲a̲ ̲v̲a̲l̲u̲e̲ ̲t̲o̲ ̲i̲n̲c̲r̲e̲a̲s̲e̲ ̲i̲t̲s̲ ̲t̲y̲p̲e̲'̲s̲ ̲u̲n̲i̲v̲e̲r̲s̲e̲ ̲l̲e̲v̲e̲l̲.̲ ̲-̲/̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲u̲p̲ ̲:̲:̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲/̲-̲-̲ ̲E̲x̲t̲r̲a̲c̲t̲s̲ ̲a̲ ̲w̲r̲a̲p̲p̲e̲d̲ ̲v̲a̲l̲u̲e̲ ̲f̲r̲o̲m̲ ̲a̲ ̲u̲n̲i̲v̲e̲r̲s̲e̲-̲l̲i̲f̲t̲e̲d̲ ̲t̲y̲p̲e̲.̲ ̲-̲/̲
  ̲ ̲ ̲ ̲ ̲ ̲ ̲d̲o̲w̲n̲ ̲:̲ ̲α̲
-/
#guard_msgs in
sf_recall
  structure ULift.{r, s} (α : Type s) : Type (max s r) where
    down : α

/--
error: the value of 'SFLCompat.Recall.Check.Tests.twice' does not match.
Original:
  fun f n => f (f n)
Restated:
  fun f n => f n

Hint: Replace the restatement with the original:
  def twice (f : Nat → Nat) (n : Nat) : Nat := f (̲f̲ ̲n)̲
-/
#guard_msgs in
sf_recall
  def twice (f : Nat → Nat) (n : Nat) : Nat := f n

/--
error: the restated command declares several names; recall one declaration at a time
---
error: the restated command declares several names; recall one declaration at a time
-/
#guard_msgs in
sf_recall
  mutual
    def one : Nat := 1
    def two : Nat := 2
  end

open List in
sf_recall
  def List.map (f : α → β) : (l : List α) → List β
    | [] => []
    | x :: xs => f x :: map f xs


-- `sorry` doesn't work
-- `sorry`로는 통과하지 못한다.

/-- warning: declaration uses `sorry` -/
#guard_msgs in
noncomputable def Foo : Nat := by sorry
/--
error: the value of 'SFLCompat.Recall.Check.Tests.Foo' does not match.
Original:
  sorry
Restated:
  sorry

Hint: Replace the restatement with the original:
  noncomputable def Foo : Nat := by sorry
---
warning: declaration uses `sorry`
-/
#guard_msgs in
sf_recall
  noncomputable def Foo : Nat := by sorry

-- field visibility is not checked
-- 필드의 공개 범위는 검사하지 않는다.

structure Bar where
  private x : Nat
  y : Bool

sf_recall
  structure Bar where
    x : Nat
    y : Bool


def poly_declaration.{u} {α : Type u} (a : α) : α := a

-- a monomorphic recall
-- 단형으로 선언을 다시 제시한다.
sf_recall
  def poly_declaration {α : Type} (a : α) : α := a

/--
error: universe parameters of 'SFLCompat.Recall.Check.Tests.poly_declaration' do not match

Hint: Replace the restatement with the original:
  def poly_declaration.̲{̲u̲}̲ {α : Type ̲u̲} (a : α) : α := a
-/
#guard_msgs in
sf_recall +strictUniverse
  def poly_declaration {α : Type} (a : α) : α := a

def rigid_levels.{u, v} (α : Type u) (β : Type v) : Type (max u v) := α × β

-- The restatement has to be monomorphic or it will be a strict check
-- 다시 제시한 선언이 단형이어야 한다. 아니면 엄격하게 검사한다.
/--
error: universe parameters of 'SFLCompat.Recall.Check.Tests.rigid_levels' do not match

Hint: Replace the restatement with the original:
  def r̵i̵g̵i̵d̵_̵l̵e̵v̵e̵l̵s̵.̵{̵w̵}̵r̲i̲g̲i̲d̲_̲l̲e̲v̲e̲l̲s̲.̲{̲u̲,̲ ̲v̲}̲ (α : Type w̵)̵u̲)̲ (β : Type w̵)̵v̲)̲ : Type w̵(̲m̲a̲x̲ ̲u̲ ̲v̲)̲ := α × β
-/
#guard_msgs in
sf_recall
  def rigid_levels.{w} (α : Type w) (β : Type w) : Type w := α × β

-- `max`
def max_specialization.{u, v} (α : Type u) (β : Type v) : Type (max u v) := α × β

sf_recall
  def max_specialization (α : Type) (β : Type 1) : Type 1 := α × β

inductive I.{u, v} (α : Type u) (β : Type v) : Type (max u v) where
  | left (value : ULift.{u, v} β) : I α β
  | right (value : ULift.{v, u} α) : I α β

sf_recall
  inductive I (α : Type) (β : Type 1) : Type 1 where
  | left (value : ULift.{0, 1} β) : I α β
  | right (value : ULift.{1, 0} α) : I α β

-- constructors need to be consistent
-- 생성자들도 서로 일관되어야 한다.

/--
error: the statement of 'SFLCompat.Recall.Check.Tests.I.right' does not match.
Original:
  {α : Type u} → {β : Type v} → ULift α → I α β
Restated:
  {α : Type} → {β : Type 1} → ULift α → I α β

Hint: Replace the restatement with the original:
  | right (value : ULift.{0̵v̲, 0̵u̲} α) : I α β
-/
#guard_msgs in
sf_recall
  inductive I (α : Type) (β : Type 1) : Type 1 where
  | left (value : ULift.{0, 1} β) : I α β
  | right (value : ULift.{0, 0} α) : I α β

end Tests

end  SFLCompat.Recall.Check
