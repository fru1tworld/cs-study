import SoftwareFoundation.«04_QC».ch05_QuickChickTool

/-!
Run the mutation experiment with
`lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack`.
The section determines which properties and mutations participate. A passing
experiment requires the baseline to pass and each selected mutant to fail.

`lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack`으로 변이 실험을
실행한다. 지정한 섹션에 따라 검사할 성질과 변이가 정해진다. 기준 구현은 통과하고 선택된 변이는
각각 실패해야 실험이 성공한다.
-/

open SoftwareFoundation.QC.QuickChickInterface
open SoftwareFoundation.QC.QuickChickTool

namespace SoftwareFoundation.QC.QuickChickCLI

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

def mutationName : Mutation → String
  | .original => "base"
  | .minusReverse => "Minus-Reverse"
  | .plusCopyPaste => "Plus-copy-paste-error"
  | .wrongAssociativity => "Wrong associativity"

def selected (o : Options) (sectionName : Section) : List Mutation :=
  let mutants := (sectionName.mutations.filter (· != .original)).zipIdx.filterMap fun (m, i) =>
    if (o.mutant.all (· == i)) && (o.tag.all (· == mutationName m)) then some m else none
  if o.base && o.mutant.isNone && o.tag.isNone then .original :: mutants else mutants

def expected (m : Mutation) : RunResult → Bool
  | .passed .. => m == .original
  | .failed .. => m != .original
  | .gaveUp .. => false

def run (o : Options) : IO UInt32 := do
  let jobs := o.sections.flatMap fun s => (selected o s).map (fun m => (s,m))
  if jobs.isEmpty then
    IO.eprintln "No mutant matches the requested section, index and tag."
    return 2
  let args : Args := { maxSuccess := o.tests }
  let mut failed := false
  for (s,m) in jobs do
    let report := runReport args (mkStdGen o.seed) (checkSection s m args.maxShrinks)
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
