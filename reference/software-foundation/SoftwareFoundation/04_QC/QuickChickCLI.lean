import SoftwareFoundation.«04_QC».ch05_QuickChickTool

/-!
# 명령줄 프로그램

이 파일은 `QuickChickTool` 장에서 설명한 명령줄 프로그램이다. 먼저 `lake build`로 프로젝트를 빌드한 뒤 다음과 같이
실행한다.

```
lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack
```

지정한 섹션에 따라 검사할 성질과 변이가 정해진다. 원래 코드는 통과하고 선택된 변이는 각각 실패해야 실험이 성공한다.
-/

open SoftwareFoundation.QC.QuickChickInterface
open SoftwareFoundation.QC.QuickChickTool

namespace SoftwareFoundation.QC.QuickChickCLI

/-!
## 옵션

`Options`의 필드는 명령줄 옵션에 대응한다. 각 옵션은 `QuickChickInterface` 장의 끝에서 설명한다.
-/

structure Options where
  sections : List Section := [.optimizations, .stack]
  seed : Nat := 0
  tests : Nat := 10000
  base : Bool := true
  mutant : Option Nat := none
  tag : Option String := none
  failfast : Bool := false
  verbose : Bool := false
  color : Bool := false

def help : String :=
  "quickchick-lean [-s optimizations|stack] [-seed N] [-tests N] " ++
  "[-nobase] [-m INDEX] [-tag NAME] [-failfast] [-v] [-color]"

/-!
`parse`는 인자를 왼쪽부터 차례로 읽으며 옵션을 갱신한다. 같은 옵션을 두 번 주면 마지막 것이 쓰인다.
-/

def parseNumber (flag value : String) : Except String Nat := do
  let some n := value.toNat? | throw (flag ++ " requires a natural number")
  return n

def parse (o : Options) : List String → Except String Options
  | [] => pure o
  | "-s" :: "optimizations" :: rest => parse { o with sections := [.optimizations] } rest
  | "-s" :: "stack" :: rest => parse { o with sections := [.stack] } rest
  | "-seed" :: s :: rest => do parse { o with seed := ← parseNumber "-seed" s } rest
  | "-tests" :: s :: rest => do parse { o with tests := ← parseNumber "-tests" s } rest
  | "-m" :: s :: rest => do parse { o with mutant := some (← parseNumber "-m" s) } rest
  | "-tag" :: s :: rest => parse { o with tag := some s } rest
  | "-nobase" :: rest => parse { o with base := false } rest
  | "-failfast" :: rest => parse { o with failfast := true } rest
  | "-v" :: rest => parse { o with verbose := true } rest
  | "-color" :: rest => parse { o with color := true } rest
  | s :: _ => throw ("unsupported argument or missing value: " ++ s ++ "\n" ++ help)

/-!
## 실험 고르기와 판정하기

변이에는 화면에 표시할 이름이 있다. `-tag`에도 이 이름을 쓴다.
-/

def mutationName : Mutation → String
  | .original => "base"
  | .minusReverse => "Minus-Reverse"
  | .plusCopyPaste => "Plus-copy-paste-error"
  | .wrongAssociativity => "Wrong associativity"

/-!
`selected`는 섹션에서 검사할 코드의 버전들을 구한다. 변이에는 섹션에 나열된 순서대로 `0`부터 번호를 매기고, 원래 코드에는
번호를 붙이지 않는다.
-/

def selected (o : Options) (sectionName : Section) : List Mutation :=
  let mutants := (sectionName.mutations.filter (· != .original)).zipIdx.filterMap fun (m, i) =>
    if (o.mutant.all (· == i)) && (o.tag.all (· == mutationName m)) then some m else none
  if o.base && o.mutant.isNone && o.tag.isNone then .original :: mutants else mutants

/-!
원래 코드는 통과하고 변이는 실패할 것으로 예상한다. 폐기된 테스트가 너무 많아 포기하는 것은 어느 경우에도 예상한 결과가
아니다.
-/

def expected (m : Mutation) : RunResult → Bool
  | .passed .. => m == .original
  | .failed .. => m != .original
  | .gaveUp .. => false

/-!
## 실행

`run`은 실험을 실행하고 하나마다 한 줄씩 출력한다. 반환값은 프로그램의 종료 코드다. 모든 결과가 예상과 같으면 `0`, 하나라도
다르면 `1`, 선택된 실험이 없으면 `2`다. 인자를 해석할 수 없을 때도 종료 코드는 `2`다.
-/

def run (o : Options) : IO UInt32 := do
  let jobs := o.sections.flatMap fun s => (selected o s).map (fun m => (s,m))
  if jobs.isEmpty then
    IO.eprintln "No mutant matches the requested section, index and tag."
    return 2
  let args : Args := { maxSuccess := o.tests }
  let mut failed := false
  for (s,m) in jobs do
    let report := runReport args (mkStdGen o.seed) (checkSection s m)
    let ok := expected m report.result
    let status := if ok then "ok" else "unexpected"
    let colored := if o.color then (if ok then "\x1b[32m" else "\x1b[31m") ++ status ++ "\x1b[0m" else status
    IO.println (reprStr s ++ " / " ++ mutationName m ++ " / " ++ colored)
    if o.verbose || !ok then IO.println (reprStr report)
    if !ok then
      failed := true
      if o.failfast then break
  return if failed then 1 else 0

end SoftwareFoundation.QC.QuickChickCLI

open SoftwareFoundation.QC.QuickChickCLI

def main (argv : List String) : IO UInt32 := do
  if argv == ["--help"] then
    IO.println help
    return 0
  else
    match parse {} argv with
    | .ok args => run args
    | .error msg => IO.eprintln msg; return 2
