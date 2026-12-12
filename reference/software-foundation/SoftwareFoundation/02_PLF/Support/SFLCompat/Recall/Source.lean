-- Software Foundations in Lean, student edition (Apache-2.0).
-- Project-local imports adapted from the Penn distribution.
-- 『Software Foundations in Lean』 학생용 판(Apache-2.0). 펜실베이니아대 배포본의 import 경로를 이
-- 프로젝트에 맞게 조정했다.
module

public meta import SoftwareFoundation.«02_PLF».Support.SFLCompat.Recall.Common

/-!
# Recall, checked byte for byte

# 바이트 단위로 확인하는 선언의 재제시

`sf_recall_source` lets a chapter restate a definition from earlier in the
development while the build checks that the restatement matches the
original's source text, byte for byte. The restated text is what the
reader already saw, and it can never drift from the original.

`sf_recall_source`로 앞선 정의를 다시 적으면 빌드 과정에서 원본 소스와 바이트 단위로 일치하는지
검사한다. 독자가 이미 본 텍스트를 그대로 제시하므로 원본과 어긋날 수 없다.

```
sf_recall_source
  def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)
```

The restated declaration is parsed but never elaborated; the check is
purely textual: after the block indentation is removed from each side, the
two texts must be equal, byte for byte. The restatement may sit at a
different indentation depth, but it may not be reflowed or respaced.

다시 적은 선언은 파싱만 하고 정교화하지 않는다. 검사 대상은 텍스트다. 양쪽의 블록 들여쓰기를
제거한 뒤 바이트 단위로 같아야 한다. 블록 깊이는 달라도 되지만 줄을 다시 나누거나 공백을 바꿀
수는 없다.

The comparison covers whole declarations only. Carving a statement out of
the original's source would require parsing it, which is only possible in
the elaboration context of its declaration site; restating only a theorem
statement is therefore the province of `sf_recall statement`, which compares
elaborated types.

비교는 선언 전체를 대상으로 한다. 원본 소스에서 명제만 잘라 내기 위해서는 파싱이 필요하고, 이는
원래 선언 위치의 정교화 문맥에서만 가능하다. 따라서 정리의 진술만 다시 제시하는 일은 정교화한
타입을 비교하는 `sf_recall statement`가 담당한다.
-/

namespace SFLCompat.Recall.Source

open Lean Elab Command

/--
`recall_source` restates a definition from earlier in the development and
checks that the restatement matches the original's source text, byte for
byte, modulo block indentation.

`recall_source`는 앞선 정의를 다시 적고 블록 들여쓰기를 제외한 나머지 소스 텍스트가 바이트
단위로 일치하는지 확인한다.
-/
syntax (name := recallSrc) "sf_recall_source " command : command

elab_rules : command
  | `(sf_recall_source $cmd:command) => do
    let decl ← declaredName cmd
    let x ← liftCoreM <| withoutExporting <|
      realizeGlobalConstNoOverloadWithInfo decl.ident
    -- The restatement is never elaborated, so it produces no info of its
    -- own. The whole compared region is one big reference to the original:
    -- hovering anywhere in it shows the original, and go-to-definition
    -- jumps to it.
-- 재제시는 정교화하지 않으므로 자체 정보가 생기지 않는다. 비교한 전체 영역을 원본 참조 하나로
-- 취급해 어느 위치에 커서를 올려도 원본을 보여 주고 ‘정의로 이동’하면 원본으로 간다.
    addConstInfo cmd x
    let restated ← sourceOfSyntax cmd
    let original ← sourceOf x
    unless dedent restated == dedent original do
      throwErrorAt cmd
        (m!"the restatement of '{privateToUserName x}' does not match its source.\n\
            Original:{indentD original}\nRestated:{indentD restated}"
          ++ (← liftCoreM <| replaceWithOriginalHint cmd (dedent original) restated))

namespace Tests

inductive Palette where
  | red | green | blue

def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)

theorem twice_id : twice id 3 = 3 := by rfl

sf_recall_source
  inductive Palette where
    | red | green | blue

sf_recall_source
  def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)

-- Leading comments are removed exactly, including the one-line, nested,
-- and line-comment forms; text without them is untouched.
-- 맨 앞의 주석은 한 줄짜리 블록 주석, 중첩 주석, 줄 주석까지 정확히 제거한다. 앞에 주석이 없는
-- 텍스트는 그대로 둔다.
#guard SFLCompat.Recall.stripLeadingComments
  "/-- d -/ theorem foo : True := trivial" == "theorem foo : True := trivial"
#guard SFLCompat.Recall.stripLeadingComments
  "/-- a /- b -/ c -/\ndef x := 1" == "def x := 1"
#guard SFLCompat.Recall.stripLeadingComments
  "/-- d -/\n-- note\n-- more\ndef x := 1" == "def x := 1"
#guard SFLCompat.Recall.stripLeadingComments "def x := 1" == "def x := 1"

/--
error: the restatement of 'SFLCompat.Recall.Source.Tests.twice' does not match its source.
Original:
  def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)
Restated:
  def twice (f : Nat → Nat) (n : Nat) : Nat := f <| f n

Hint: Replace the restatement with the original:
  def twice (f : Nat → Nat) (n : Nat) : Nat := f <̵|̵ ̵(̲f n)̲
-/
#guard_msgs in
sf_recall_source
  def twice (f : Nat → Nat) (n : Nat) : Nat := f <| f n

-- Reflowing the original is rejected even though the tokens agree.
-- 토큰이 같아도 원본의 줄 배치를 바꾸면 거부한다.
/--
error: the restatement of 'SFLCompat.Recall.Source.Tests.twice' does not match its source.
Original:
  def twice (f : Nat → Nat) (n : Nat) : Nat := f (f n)
Restated:
  def twice (f : Nat → Nat) (n : Nat) : Nat :=
      f (f n)

Hint: Replace the restatement with the original:
  def twice (f : Nat → Nat) (n : Nat) : Nat :=
  ̵  ̵ ̵ ̵f (f n)
-/
#guard_msgs in
sf_recall_source
  def twice (f : Nat → Nat) (n : Nat) : Nat :=
    f (f n)

/--
error: the restated command declares several names; recall one declaration at a time
---
error: the restated command declares several names; recall one declaration at a time
-/
#guard_msgs in
sf_recall_source
  mutual
    def one : Nat := 1
    def two : Nat := 2
  end

end Tests

end SFLCompat.Recall.Source
