-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

public meta import Lean.Elab.Command

namespace SFLCompat.Recall

open Lean Elab Command
public meta section

/-- All `declId` nodes in a command, in source order. -/
-- 명령 안의 모든 `declId` 노드를 소스에 나타난 순서대로 나열한다.
partial def declIds (stx : Syntax) : Array Syntax :=
  let inner := stx.getArgs.flatMap declIds
  if stx.isOfKind ``Lean.Parser.Command.declId then #[stx] ++ inner else inner

/-- The syntax and written name of the single declaration in a recall command. -/
-- 선언을 다시 제시하는 명령에 들어 있는 유일한 선언의 구문과 표기한 이름이다.
structure DeclSyntax where
  ident : Syntax
  written : Name

/--
The `declId` node of a declaration command, together with the name written
in it. A command that declares several names (a `mutual` block) or none (an
anonymous `instance`, an `example`) is rejected.

선언 명령의 `declId` 노드와 거기에 적힌 이름을 구한다. 여러 이름을 선언하는 명령(`mutual`
블록)이나 이름을 선언하지 않는 명령(익명 `instance`, `example`)은 거부한다.
-/
def declaredName (cmd : Syntax) : CommandElabM DeclSyntax := do
  let defined := declIds cmd
  match h : defined.size with
  | 0 => throwErrorAt cmd "the restated command does not declare a name"
  | 1 =>
    let declId := defined[0]
    return { ident := declId[0], written := declId[0].getId }
  | n + 2 =>
    for h : i in 0...(n + 1) do
      logErrorAt defined[i]
        "the restated command declares several names; recall one declaration at a time"
    throwErrorAt defined[n + 1]
      "the restated command declares several names; recall one declaration at a time"

/--
Removes the block indentation of a declaration's source text. The first
line starts at the declaration's first token and has no indentation of its
own; each following line is stripped of the smallest indentation found
among the non-blank ones. Restatements of the same text at different block
depths dedent to identical strings, and every other difference survives
dedenting.

선언의 소스 텍스트에서 블록 들여쓰기를 없앤다. 첫 줄은 선언의 첫 토큰부터 시작하므로 자체
들여쓰기가 없다. 이후 줄은 빈 줄을 제외한 최소 들여쓰기만큼 제거한다. 그러면 블록 깊이만 다른
같은 선언은 같은 문자열이 되고 그 밖의 차이는 모두 남는다.
-/
def dedent (s : String) : String :=
  match indentWidth s, s.splitOn "\n" with
  | some n, first :: rest =>
    "\n".intercalate (first :: rest.map (fun l => String.ofList (l.toList.drop n)))
  | _, _ => s
where
  /-- The smallest indentation among the non-blank continuation lines. -/
-- 첫 줄 이후의 비어 있지 않은 줄 중 가장 작은 들여쓰기 너비다.
  indentWidth (s : String) : Option Nat :=
    s.splitOn "\n" |>.drop 1 |>.map (·.toList)
      |>.filter (fun l => !l.all (·.isWhitespace))
      |>.map (fun l => (l.takeWhile (· == ' ')).length)
      |>.min?

/--
Indents the continuation lines of dedented source text by `n` spaces, so
that the text reads correctly at the block depth of a restatement.

공통 들여쓰기를 제거한 소스의 둘째 줄부터 `n`칸씩 들여쓴다. 다시 제시할 블록 깊이에 맞춰
올바르게 보이게 한다.
-/
def reindent (s : String) (n : Nat) : String :=
  match s.splitOn "\n" with
  | [] => s
  | first :: rest =>
    let pad := String.ofList (List.replicate n ' ')
    "\n".intercalate (first :: rest.map fun l =>
      if l.toList.all (·.isWhitespace) then l else pad ++ l)

/--
Removes the comments from the front of dedented source text, together with
the whitespace around them, so that a suggestion offered for a restatement
that carries no comments does not introduce any. The text of a declaration
or of a constructor begins with its doc comment when it has one, possibly
accompanied by ordinary comments, and a leading block comment ends at its
depth-balanced closing delimiter, so a character scan recognizes the
leading run of comments exactly. A comment elsewhere in the text cannot be
recognized without lexing and is left in place.

공통 들여쓰기를 제거한 텍스트의 맨 앞에서 주석과 주변 공백을 제거한다. 원래 주석이 없는 재제시에
제안이 새 주석을 붙이는 일을 막는다. 선언이나 생성자에 문서 주석이 있으면 해당 주석부터 텍스트가
시작하고 일반 주석이 함께 있을 수도 있다. 블록 주석은 중첩 깊이가 맞는 닫는 구분자에서 끝나므로
문자를 순회해 맨 앞의 주석들을 정확히 찾아낼 수 있다. 다른 위치의 주석은 어휘 분석 없이 식별할
수 없어 그대로 둔다.
-/
def stripLeadingComments (s : String) : String := Id.run do
  let mut cs := s.toList.dropWhile (·.isWhitespace)
  repeat
    if cs.take 2 == ['/', '-'] then
      cs := cs.drop 2
      let mut depth := 1
      while depth > 0 do
        match cs with
        | [] => return s
        | '/' :: '-' :: rest => depth := depth + 1; cs := rest
        | '-' :: '/' :: rest => depth := depth - 1; cs := rest
        | _ :: rest => cs := rest
    else if cs.take 2 == ['-', '-'] then
      cs := cs.dropWhile (· != '\n')
    else
      break
    cs := cs.dropWhile (·.isWhitespace)
  return String.ofList cs

/--
A clickable suggestion that replaces the restated text at `span` with
`original`, which must already be dedented. The original's indentation is
moved to match the restatement's: the restatement's own indentation width
when it has continuation lines, one step past the span's start column when
it does not.

`span`에 있는 재제시 텍스트를 이미 공통 들여쓰기를 제거한 `original`로 바꾸는 클릭 가능한
제안이다. 재제시가 여러 줄이면 그 들여쓰기 너비를 따르고, 한 줄이면 범위 시작 열보다 한 단계 더
들어가도록 원본의 들여쓰기를 조정한다.
-/
def replaceWithOriginalHint [Monad m] [MonadFileMap m] [MonadLiftT CoreM m]
    (span : Syntax) (original restated : String) : m MessageData := do
  let fileMap ← getFileMap
  let k := match dedent.indentWidth restated, span.getRange? with
    | some k, _ => k
    | none, some r => (fileMap.toPosition r.start).column + 2
    | none, none => 2
  MessageData.hint m!"Replace the restatement with the original:"
    #[{ suggestion := .string (reindent original k), span? := some span }]

/--
The source text of the declaration of `x`, from the file that declared it.

`x`를 선언한 파일에서 가져온 선언의 원본 텍스트다.

The location comes from the declaration range that Lean records for every
constant. A declaration from the current file is read out of the file map;
one from an imported module is read from its source file, found on the
source search path. In a book build the whole project's sources are on that
path, so definitions can be recalled across chapters.

위치는 Lean이 상수마다 기록하는 선언 범위에서 얻는다. 현재 파일의 선언은 파일 맵에서 읽고,
import한 모듈의 선언은 소스 검색 경로에서 파일을 찾아 읽는다. 책을 빌드할 때는 프로젝트 전체
소스가 이 경로에 있으므로 다른 장의 정의도 다시 제시할 수 있다.
-/
def sourceOf [Monad m] [MonadEnv m] [MonadError m] [MonadFileMap m]
    [MonadLiftT IO m] [MonadLiftT BaseIO m] (x : Name) : m String := do
  let some ranges ← findDeclarationRanges? x
    | throwError "no declaration range recorded for '{x}'"
  let env ← getEnv
  let text ←
    match env.getModuleIdxFor? x with
    | none => pure (← getFileMap)
    | some idx => do
      let modName := env.allImportedModuleNames[idx.toNat]!
      let sp ← getSrcSearchPath
      let some path ← sp.findModuleWithExt "lean" modName
        | throwError "source for module '{modName}' is not on the search path"
      pure (FileMap.ofString (← IO.FS.readFile path))
  return String.Pos.Raw.extract text.source
    (text.ofPosition ranges.range.pos) (text.ofPosition ranges.range.endPos)

/-- The source text of a piece of syntax in the current file. -/
-- 현재 파일에서 특정 구문에 해당하는 소스 텍스트다.
def sourceOfSyntax [Monad m] [MonadError m] [MonadFileMap m]
    (stx : Syntax) : m String := do
  let some r := stx.getRange?
    | throwErrorAt stx "no source range"
  return String.Pos.Raw.extract (← getFileMap).source r.start r.stop

end

end SFLCompat.Recall
