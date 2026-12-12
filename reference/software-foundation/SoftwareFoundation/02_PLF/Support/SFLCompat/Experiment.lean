-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

public meta import Lean.Elab.BuiltinCommand

namespace SFLCompat.Experiment

open Lean Elab Command

meta section

-- Copied from `SubVerso.Compat` to avoid making generated projects depend on verso.
-- We want to have info state and messages available right after the elaboration,
-- so we need to disable `Elab.async` which would let diagnostics produced asynchronously
-- through spanshot tasks.
-- 생성된 프로젝트가 Verso에 의존하지 않도록 `SubVerso.Compat`에서 가져왔다. 정교화 직후 정보
-- 상태와 메시지를 확인하려면 스냅샷 작업에서 비동기로 진단을 생성하는 `Elab.async`를 꺼야 한다.
private def commandWithoutAsync (act : CommandElabM Unit) : CommandElabM Unit := do
  match (← get).scopes with
  | [] => act
  | h :: t =>
    let mut orig : Option Bool := none
    try
      orig := h.opts.get? `Elab.async
      modify fun s => { s with scopes := { h with opts := h.opts.setBool `Elab.async false } :: t }
      act
    finally
      if let h :: t := (← get).scopes then
        let opts := orig.map (h.opts.setBool `Elab.async) |>.getD (h.opts.erase `Elab.async)
        modify fun s => { s with scopes := { h with opts := opts } :: t }

private def withRestoringState (keepMsgs : Bool) (m : CommandElabM Unit) : CommandElabM Unit := do
  let savedState ← get
  try
    m
  finally
    let state ← get
    set { savedState with
      -- Preserve the info tree
-- 정보 트리를 보존한다.
      infoState := state.infoState
      messages := if keepMsgs then state.messages else savedState.messages }

namespace IndentedCommands

/-! # Block Commands Parser

# 명령 블록 파서
  Parse an indented command block. Commands are separated by new lines.
  Since we want to capture parsing errors in `sf_expect_failure_in`,
  we can't use Lean command parser directly in our command's syntax,
  because any parsing error occurred would fail `sf_expect_failure_in` itself.
  One possible solution is to first parse the whole indented body as raw syntax,
  and then run Lean's command parser followed by command elaboration.

들여쓴 명령 블록을 파싱한다. 명령은 줄바꿈으로 구분한다. `sf_expect_failure_in` 안의 파싱 오류를
포착해야 하므로 이 명령의 구문에 Lean 명령 파서를 직접 쓸 수 없다. 파싱 오류가 나면
`sf_expect_failure_in` 자체가 실패하기 때문이다. 한 가지 방법은 먼저 들여쓴 본문 전체를 원시
구문으로 읽은 뒤 Lean 명령 파서를 실행하고 정교화하는 것이다.
-/

open Parser

private def rawLineEndFn : ParserFn :=
  eoiFn <|> satisfyFn (· == '\n') "line break"

/-- Consumes everything until the next newline and then consumes the newline itself. -/
-- 다음 줄바꿈까지의 모든 내용과 줄바꿈 자체를 소비한다.
private def rawLineFn : ParserFn :=
  takeUntilFn (· == '\n') >> rawLineEndFn

/- For each line after the first body line, consumes leading whitespaces.
  If it's blank, consumes the newline; otherwise consumes the line
  requiring the indentation.

본문의 첫 줄 뒤부터는 각 줄의 앞쪽 공백을 소비한다. 빈 줄이면 줄바꿈도 소비하고, 그렇지 않으면
필요한 들여쓰기가 있는지 확인하면서 그 줄을 소비한다.
-/
private def rawIndentedLineFn : ParserFn := atomicFn <|
  takeWhileFn (· == ' ') >>
  (satisfyFn (· == '\n') "line break" <|>
    (checkColGeFn "indented command sequence" >> rawLineFn))

private def rawCommandBlockFn : ParserFn :=
  rawFn (rawLineFn >> manyFn rawIndentedLineFn) (trailingWs := true)

private def rawCommandBlock : Parser := { fn := rawCommandBlockFn }

@[combinator_parenthesizer rawCommandBlock]
private def rawCommandBlock.parenthesizer := PrettyPrinter.Parenthesizer.visitToken

@[combinator_formatter rawCommandBlock]
private def rawCommandBlock.formatter := PrettyPrinter.Formatter.visitAtom Name.anonymous

private partial def runRawCmdsAux
    (ictx : InputContext) (pstate : ModuleParserState) : CommandElabM Unit := do
  let state ← get
  let scope := state.scopes.head!
  let pctx :=  {
      env := state.env
      options := scope.opts
      currNamespace := scope.currNamespace
      openDecls := scope.openDecls : ParserModuleContext
    }
  let (cmd, pstate, messages) := parseCommand ictx pctx pstate state.messages
  modify fun state => { state with messages }
  unless cmd.isOfKind ``Command.eoi do
    elabCommand cmd
    runLinters cmd
    unless isTerminalCommand cmd do
      runRawCmdsAux ictx pstate

/- Recovers the source info and elaborates the commands -/
-- 소스 정보를 복원하고 명령을 정교화한다.
private def runRawCmds (body : Syntax) : CommandElabM Unit := do
  let some source := body.getSubstring? (withLeading := false) (withTrailing := false)
    | throwErrorAt body "command sequence has no source range"
  let fileName ← getFileName
  let fileMap ← getFileMap
  -- Recall that `rawIndentedLineFn` may consume whitespaces after the newline.
  -- Here we move the ending back to the last non-whitespace character to produce
  -- correctly positioned diagnostics.
-- `rawIndentedLineFn`은 줄바꿈 뒤의 공백까지 소비할 수 있다. 진단 위치가 정확하도록 끝 위치를
-- 마지막 공백 아닌 문자로 되돌린다.
  let stopPos := source.trimRight.stopPos
  if h : stopPos ≤ fileMap.source.rawEndPos then
    let ictx := InputContext.mk fileMap.source fileName
      (fileMap := fileMap) (endPos := stopPos) (endPos_valid := h)
    runRawCmdsAux ictx { pos := source.startPos, recovering := false, hasLeading := false }
  else
    throwErrorAt body "invalid command-sequence source range"

end IndentedCommands

end

public meta section

open Parser IndentedCommands

/--
Elaborates the enclosed commands and reports their diagnostics,
but discards their effects afterwards.

블록 안의 명령을 정교화하고 진단 결과를 보고한 뒤, 해당 명령들이 남긴 효과를 되돌린다.

Example:

예:
```lean
sf_experiment
  def hidden : Nat := 1
  #check hidden
-- `hidden` is not available here.
```
-/
def experimentTk := leading_parser
  "sf_experiment"

@[command_parser] def experimentCmd := leading_parser
  experimentTk >> checkLinebreakBefore "indented command sequence" >>
    checkColGt "indented command sequence" >> withPosition rawCommandBlock

/--
Succeeds only if the enclosed commands fail.
Diagnostics from the expected failure are suppressed.

블록 안의 명령이 실패한 경우에만 성공한다. 예상한 실패에서 나온 진단은 표시하지 않는다.

Example:

예:
```lean
sf_expect_failure_in
  example : 1 = 2 := by rfl
```
-/
def expectFailureTk := leading_parser
  "sf_expect_failure_in"

/-
  Like `sf_expect_failure_in` but reports the diagnostics.

`sf_expect_failure_in`과 같지만 진단을 표시한다.
-/
def expectFailureInfoTk := leading_parser
  "sf_expect_failure_in?"

@[command_parser] def expectFailureCmd := leading_parser
  expectFailureTk >> checkLinebreakBefore "indented command sequence" >>
    checkColGt "indented command sequence" >> withPosition rawCommandBlock

@[command_parser] def expectFailureInfoCmd := leading_parser
  expectFailureInfoTk >> checkLinebreakBefore "indented command sequence" >>
    checkColGt "indented command sequence" >> withPosition rawCommandBlock

@[command_elab experimentCmd]
def elabExperimentCmd : CommandElab := fun stx => do
  let body := stx.getArgs.back!
  commandWithoutAsync <| withRestoringState true do
    runRawCmds body

@[command_elab expectFailureCmd, command_elab expectFailureInfoCmd]
def elabExpectFailureCmd : CommandElab := fun stx => do
  let keepMsgs := stx.isOfKind ``expectFailureInfoCmd
  unless keepMsgs || stx.isOfKind ``expectFailureCmd do
    throwUnsupportedSyntax
  let tk := stx[0]
  let body := stx.getArgs.back!
  commandWithoutAsync <| withRestoringState keepMsgs do
    withRef tk <| failIfSucceeds <| runRawCmds body

end

namespace Tests

/--
@ +3:11...+4:8
info: unexpected token '#check'; expected 'with'
---
@ +3:4...9
info: Missing cases:
_
---
@ +4:2...8
info: 1 : Nat
-/
#guard_msgs (positions := true) in
sf_expect_failure_in?
  def f (n : Nat) : Nat :=
    match n
  #check 1

/-- info: Nat : Type -/
#guard_msgs in
#check Nat

/--
info: SFLCompat.Experiment.Tests.x : Nat
---
info: 3
-/
#guard_msgs in
sf_experiment
  def x : Nat := 1
  #check x
  def f : Nat → Nat
    | 0 => 0
    | n + 1 => n + 2
  #eval f 2

/-- error: Unknown identifier `x` -/
#guard_msgs in
#check x

/--
error: Type mismatch
  "qwq"
has type
  String
but is expected to have type
  Nat
-/
#guard_msgs in
sf_experiment
  def y : Nat := "qwq"

/-- info: invalid 'import' command, it must be used in the beginning of the file -/
#guard_msgs in
sf_expect_failure_in?
  import Lean

/-- warning: using 'exit' to interrupt Lean -/
#guard_msgs in
sf_experiment
  #exit

end Tests

end SFLCompat.Experiment
