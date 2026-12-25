import SoftwareFoundation.«04_QC».ch06_QuickChickInterface

/-!
# 명령줄에서 큰 프로젝트 테스트하기
-/

namespace SoftwareFoundation.QC.QuickChickTool

open SoftwareFoundation.QC.QuickChickInterface

/-!
## 개요

이 장에서는 지금까지 본 예제보다 큰 프로젝트의 테스트를 어떻게 구성하는지 살펴본다. 필요한 것은 세 가지다.

  - 여러 테스트를 한꺼번에 실행하는 방법
  - 테스트 자체가 쓸 만한지 확인하는 변이 테스트
  - 지금 관심 있는 것만 실행할 수 있도록 테스트와 변이를 섹션별로 나누는 방법

원래의 QuickChick은 소스 파일에 적은 특별한 주석을 읽는 별도의 명령줄 도구로 이 기능들을 제공한다. 여기서는 Lean 안에서
직접 만든다. 테스트와 변이, 섹션은 평범한 정의이고, `runSection` 함수가 이들을 실행한다. 같은 디렉터리의
`QuickChickCLI.lean` 파일은 전체를 작은 명령줄 프로그램으로 감싼다.

예제로 쓰는 코드는 고수준 식 언어를 저수준 스택 기계로 옮기는 간단한 컴파일러다. QuickChick 저장소의 `stack-compiler`
예제(https://github.com/QuickChick/QuickChick/tree/master/examples/stack-compiler)를 본떴다.

먼저 프로그램을 실행하고 결과를 보자. `lake build`로 프로젝트를 빌드한 뒤 프로젝트 디렉터리에서 다음 명령을 실행한다.

```
lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean
```

```
SoftwareFoundation.QC.QuickChickTool.Section.optimizations / base / ok
SoftwareFoundation.QC.QuickChickTool.Section.optimizations / Minus-Reverse / ok
SoftwareFoundation.QC.QuickChickTool.Section.optimizations / Plus-copy-paste-error / ok
SoftwareFoundation.QC.QuickChickTool.Section.stack / base / ok
SoftwareFoundation.QC.QuickChickTool.Section.stack / Wrong associativity / ok
SoftwareFoundation.QC.QuickChickTool.Section.stack / Plus-copy-paste-error / ok
```

각 줄은 실험 하나의 결과로, 섹션, 검사한 코드의 버전, 결과가 예상과 같은지를 차례로 보여 준다. `base`는 고치지 않은 원래
코드다. 다른 버전에는 일부러 넣은 오류가 있고, 이때 예상하는 결과는 테스트의 실패다. 이것이 왜 유용한지는 뒤에서 살펴본다.

## 산술식

고수준 언어는 자연수 리터럴과 덧셈, 뺄셈, 곱셈으로 구성된 작은 산술 언어다.
-/

inductive Exp where
  | num (n : Nat)
  | plus (a b : Exp)
  | minus (a b : Exp)
  | mult (a b : Exp)
  deriving Repr, DecidableEq

/-!
`eval` 함수는 식을 평가해 수를 구한다. 뺄셈은 `Nat`의 뺄셈이므로 결과가 `0`보다 작아지지 않는다.
-/

def eval : Exp → Nat
  | .num n => n
  | .plus a b => eval a + eval b
  | .minus a b => eval a - eval b
  | .mult a b => eval a * eval b

/-!
이제 불필요한 연산을 없애는 간단한 최적화를 작성해 보자. 식에서 0을 더하거나 빼는 연산이 나타나면 제거한다.
-/

def optimize : Exp → Exp
  | .num n => .num n
  | .plus a (.num 0) => optimize a
  | .plus (.num 0) b => optimize b
  | .plus a b => .plus (optimize a) (optimize b)
  | .minus a (.num 0) => optimize a
  | .minus a b => .minus (optimize a) (optimize b)
  | .mult a b => .mult (optimize a) (optimize b)

/-!
이제 최적화기의 정확성을 표현하는 간단한 성질을 쓸 수 있다. 최적화한 식을 평가한 값은 원래 식을 평가한 값과 같아야 한다.
-/

def optimizeCorrectProp (e : Exp) : Bool := eval (optimize e) == eval e

/-!
이 성질을 검사하려면 식의 생성기와 축소기가 필요하다. `Exp`는 단순한 자료형이므로 `deriveQC Exp` 명령에 둘 다 맡길 수도
있지만 여기서는 직접 작성했다. 생성기는 최대 깊이를 수로 받는다. 깊이가 `0`이면 리터럴을 만들고, 그 밖에는 리터럴과 세
연산 가운데 하나를 균등하게 고른다.
-/

def genExp : Nat → G Exp
  | 0 => Exp.num <$> Gen.arbitrary
  | n+1 =>
    let child := genExp n
    let pair (op : Exp → Exp → Exp) : G Exp := do pure (op (← child) (← child))
    let literal := Exp.num <$> Gen.arbitrary
    oneOf literal [literal, pair .plus, pair .minus, pair .mult]

/-!
축소기는 연산을 피연산자 하나로 바꾸거나 피연산자 하나를 축소한다.
-/

def shrinkExp : Exp → List Exp
  | .num 0 => []
  | .num (n+1) => [.num 0, .num ((n+1)/2)]
  | .plus a b => [a,b] ++ (shrinkExp a).map (fun x => .plus x b) ++ (shrinkExp b).map (.plus a)
  | .minus a b => [a,b] ++ (shrinkExp a).map (fun x => .minus x b) ++ (shrinkExp b).map (.minus a)
  | .mult a b => [a,b] ++ (shrinkExp a).map (fun x => .mult x b) ++ (shrinkExp b).map (.mult a)

def checkOptimizer := forAllShrink (sized genExp) shrinkExp optimizeCorrectProp

#checkQC checkOptimizer using 0
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0, counts := [] }

/-!
모든 테스트를 통과한다. 이 성질은 한 걸음 더 나아가 증명할 수도 있다. 그러면 빠지는 입력이 하나도 없다.
-/

theorem optimize_correct (e : Exp) : eval (optimize e) = eval e := by
  fun_induction optimize e <;> simp_all [eval]

/-!
## 저수준 스택 기계

두 번째 부분은 산술식을 위한 저수준 스택 기계다. 명령어 집합은 고수준 식 언어와 밀접하게 대응한다.
-/

inductive Instr where
  | push (n : Nat)
  | plus | minus | mult
  deriving Repr, DecidableEq

/-!
다음은 스택 기계의 실행 방법이다. 자연수 리스트인 현재 `stack`과 실행할 프로그램을 받아 실행 후의 스택을 만든다.

  - 프로그램이 비어 있으면 현재 `stack`을 반환한다.
  - `push`로 수를 넣을 때는 리스트의 맨 앞에 추가한 뒤 나머지 프로그램을 실행한다.
  - 산술 연산은 스택 맨 위의 두 수에 적용한다. 그 둘을 연산 결과로 대체하고 나머지 프로그램을 실행한다. 맨 위에 있는 수가
    첫 번째 피연산자다.
  - 스택에 원소가 두 개 미만인데 이항 연산을 시도하면 그 명령을 건너뛰고 나머지를 실행한다.
-/

def execute (stack : List Nat) : List Instr → List Nat
  | [] => stack
  | .push n :: p => execute (n :: stack) p
  | op :: p =>
    match stack with
    | m :: n :: s =>
      match op with
      | .plus => execute ((m + n) :: s) p
      | .minus => execute ((m - n) :: s) p
      | .mult => execute ((m * n) :: s) p
      | .push v => execute (v :: stack) p
    | _ => execute stack p

/-!
이제 식을 대응하는 스택 명령어열로 컴파일할 수 있다.
-/

def compile : Exp → List Instr
  | .num n => [.push n]
  | .plus a b => compile a ++ compile b ++ [.plus]
  | .minus a b => compile a ++ compile b ++ [.minus]
  | .mult a b => compile a ++ compile b ++ [.mult]

/-!
위 컴파일 코드에는 처음 컴파일러를 만들 때 하기 쉬운 실수가 들어 있다. 테스트를 실행하기 전에 찾아낼 수 있을까?

식 `e`를 컴파일한 명령어열을 실행하면 스택에는 원소가 하나만 남고 그 값은 `eval e`여야 한다.
-/

def compilesCorrectly (e : Exp) : Bool := execute [] (compile e) == [eval e]

def checkCompiler := forAllShrink (sized genExp) shrinkExp compilesCorrectly

#checkQC checkCompiler using 0
-- ==> { result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--               2
--               0
--               ["SoftwareFoundation.QC.QuickChickTool.Exp.minus\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 0)\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 1)"],
--   counts := [] }

/-!
반례는 `.minus (.num 0) (.num 1)`이다. 뺄셈에는 교환법칙이 성립하지 않는데 두 피연산자를 잘못된 순서로 컴파일한 것이
문제다. 나중에 컴파일한 피연산자가 스택 맨 위에 놓이므로, `compile`을 쓰면 기계가 `0 - 1` 대신 `1 - 0`을 계산한다. 다른
반례 하나를 계산으로 확인해 보자.
-/

example : compilesCorrectly (.minus (.num 2) (.num 1)) = false := rfl

/-!
올바른 컴파일러는 두 번째 피연산자의 코드를 앞에 둔다.
-/

def compileCorrect : Exp → List Instr
  | .num n => [.push n]
  | .plus a b => compileCorrect b ++ compileCorrect a ++ [.plus]
  | .minus a b => compileCorrect b ++ compileCorrect a ++ [.minus]
  | .mult a b => compileCorrect b ++ compileCorrect a ++ [.mult]

/-!
이 컴파일러가 옳다는 것은 증명할 수 있다. 귀납법을 쓰려면 더 일반적인 진술이 필요하다. 컴파일한 코드가 임의의 스택에서
실행되고 그 뒤에 임의의 명령어가 이어진다고 두는 것이다.
-/

theorem compileCorrect_continuation (e : Exp) (stack : List Nat) (suffix : List Instr) :
    execute stack (compileCorrect e ++ suffix) = execute (eval e :: stack) suffix := by
  induction e generalizing stack suffix with
  | num n => rfl
  | plus a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]
  | minus a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]
  | mult a b ha hb => simp [compileCorrect, List.append_assoc, hb, ha, execute, eval]

theorem compileCorrect_sound (e : Exp) : execute [] (compileCorrect e) = [eval e] := by
  simpa [execute] using compileCorrect_continuation e [] []

/-!
## 이름 붙은 성질과 테스트 묶음

앞선 장에서는 성질 바로 옆에 `#checkQC` 명령을 적어 검사했다. 이 명령은 Lean이 파일을 처리할 때마다, 즉 파일을 컴파일하거나
명령 위쪽을 고칠 때마다 실행된다. 작은 예제에서는 대개 이 정도로 충분하지만, 파일이 크거나 여러 파일로 나뉘거나 검사할
성질이 많으면 번거로워진다.

다른 방법은 테스트를 정의로 남겨 두고 원할 때 명령 하나로 모두 실행하는 것이다. 그러려면 테스트마다 앞의
`checkOptimizer`처럼 이름 붙은 검사기로 만들어야 한다.
`#checkQC forAll (sized genExp) (fun e => eval (optimize e) == eval e) using 0`처럼 이름 없는 검사기도 똑같이 실행되지만
다른 코드에서 가리킬 수가 없다.

## 변이 테스트

무작위 테스트를 할 때는 테스트 자체가 충분한지 궁금해진다. 10,000회 통과했다면 프로그램이 정확한 걸까, 아니면 입력 공간을
충분히 살펴보지 못한 걸까? 언제 충분히 검사했다고 할 수 있을까? 변이 테스트는 프로그램이나 검사할 성질에 일부러 오류를 넣고
테스트가 이를 찾아내는지 확인해 이런 질문에 답한다.

넣을 오류들은 열거형으로 나열한다. 오류는 한 번에 하나만 활성화하며, `original`은 오류가 없는 올바른 코드를 나타낸다.
-/

inductive Mutation where
  | original | plusCopyPaste | minusReverse | wrongAssociativity
  deriving Repr, DecidableEq

/-!
검사 대상 함수마다 `Mutation`을 인자로 더 받는 변형을 만들고, 오류를 넣을 자리에서 이 인자를 확인하게 한다. `evalWith`에는
복사·붙여넣기 실수로 덧셈에서 첫 번째 피연산자를 두 번 평가하는 오류를 넣을 수 있다. 오류가 모든 깊이에서 활성화되도록
재귀 호출에도 `m`을 넘겨야 한다.
-/

def evalWith (m : Mutation) : Exp → Nat
  | .num n => n
  | .plus a b => evalWith m a + (if m = .plusCopyPaste then evalWith m a else evalWith m b)
  | .minus a b => evalWith m a - evalWith m b
  | .mult a b => evalWith m a * evalWith m b

/-!
`optimizeWith`에서 변이 `minusReverse`를 켜면 `e - 0`을 `e`로 바꾸는 최적화 대신 `0 - e`를 `e`로 바꾸는 잘못된 최적화를
한다.
-/

def optimizeWith (m : Mutation) : Exp → Exp
  | .num n => .num n
  | .plus a (.num 0) => optimizeWith m a
  | .plus (.num 0) b => optimizeWith m b
  | .plus a b => .plus (optimizeWith m a) (optimizeWith m b)
  | .minus a b =>
    if m = .minusReverse then
      match a with
      | .num 0 => optimizeWith m b
      | _ => .minus (optimizeWith m a) (optimizeWith m b)
    else
      match b with
      | .num 0 => optimizeWith m a
      | _ => .minus (optimizeWith m a) (optimizeWith m b)
  | .mult a b => .mult (optimizeWith m a) (optimizeWith m b)

/-!
컴파일러에는 기록해 둘 실수가 이미 있다. 처음에 작성한 `compile`이다. 변이 `wrongAssociativity`는 `compileCorrect` 대신
`compile`을 쓴다.

변이를 이렇게 작성하면 `original`일 때의 변형이 정작 우리가 관심을 두는 함수와 달라질 위험이 있다. 다음 정리들은 그럴 일이
없음을 보인다.
-/

theorem evalWith_original (e : Exp) : evalWith .original e = eval e := by
  induction e <;> simp_all [evalWith, eval]

theorem optimizeWith_original (e : Exp) : optimizeWith .original e = optimize e := by
  fun_induction optimize e <;> simp_all [optimizeWith]

/-!
## 섹션

큰 프로젝트를 작업할 때는 지금 바꾸고 있는 부분에 테스트를 집중할 수 있어야 한다. 예를 들어 고수준 언어의 최적화기를 고치는
동안 이미 통과한 코드 생성기 테스트까지 매번 다시 돌릴 필요는 없다. 이때 섹션을 사용한다. 섹션에는 구현의 한 측면에
해당하고 함께 실행할 테스트와 변이를 모은다.

여기서는 최적화기와 스택 컴파일러를 위한 섹션을 하나씩 둔다. Lean의 `section` 명령과는 관계가 없다.
-/

inductive Section where
  | optimizations | stack
  deriving Repr

/-!
섹션마다 원래 코드를 맨 앞에 두고 그 섹션의 성질이 잡아내야 할 변이들을 나열한다. 두 성질 모두 평가 함수를 쓰므로
`evalWith`의 오류는 두 섹션에 모두 들어 있다. 최적화기의 오류와 컴파일러의 오류는 각자의 섹션에만 들어 있다.
-/

def Section.mutations : Section → List Mutation
  | .optimizations => [.original, .minusReverse, .plusCopyPaste]
  | .stack => [.original, .wrongAssociativity, .plusCopyPaste]

/-!
`checkSection`은 섹션 하나와 변이 하나에 대한 검사기를 만든다.
-/

def checkSection (sectionName : Section) (m : Mutation) : Checker :=
  let property : Exp → Bool := match sectionName with
    | .optimizations => fun e => evalWith m (optimizeWith m e) == evalWith m e
    | .stack => fun e =>
      let prog := if m = .wrongAssociativity then compile e else compileCorrect e
      execute [] prog == [evalWith m e]
  forAllShrink (sized genExp) shrinkExp property

/-!
마지막으로 `runSection`은 원래 코드와 섹션의 모든 변이에 대해 이 검사기를 실행한다. 모든 실행에서 같은 시드를 쓴다.
-/

def runSection (sectionName : Section) (args : Args) (seed : StdGen) :
    List (Mutation × RunResult) :=
  sectionName.mutations.map fun m =>
    (m, runChecks args seed (checkSection sectionName m))

#eval runSection .optimizations {} (mkStdGen 0)
-- ==> [(SoftwareFoundation.QC.QuickChickTool.Mutation.original,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0),
--  (SoftwareFoundation.QC.QuickChickTool.Mutation.minusReverse,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--     7
--     0
--     ["SoftwareFoundation.QC.QuickChickTool.Exp.minus\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 0)\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 1)"]),
--  (SoftwareFoundation.QC.QuickChickTool.Mutation.plusCopyPaste,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
--     1
--     0
--     ["SoftwareFoundation.QC.QuickChickTool.Exp.plus\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 0)\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 1)"])]

/-!
원래 코드에서는 10,000번의 테스트에서 모두 성질이 성립하고, 두 변이에서는 예상대로 실패한다. 반례도 이해하기 쉽다. 첫 번째
변이는 `0 - 1`을 `1`로 최적화한다. 두 번째 변이는 `0 + 1`을 `0`으로 평가하는데, 최적화한 식 `1`은 여전히 `1`로 평가된다.

변이가 모든 테스트를 통과하면 어떨까? 테스트가 너무 약해서 오류를 알아채지 못한다는 뜻이다. 테스트를 늘리거나 생성기를
개선하거나 더 강한 성질이 필요할 수 있다. 바뀐 프로그램이 원래와 똑같이 동작해서 애초에 오류가 아니었을 수도 있다.
테스트를 한 번만 실행하면 이런 상황을 일부러 만들 수 있다. 첫 테스트는 크기가 `0`이라 리터럴만 입력으로 받는데, 리터럴에는
어느 오류도 영향을 주지 않는다.
-/

#eval runSection .stack { maxSuccess := 1 } (mkStdGen 0)
-- ==> [(SoftwareFoundation.QC.QuickChickTool.Mutation.original,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 1 0),
--  (SoftwareFoundation.QC.QuickChickTool.Mutation.wrongAssociativity,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 1 0),
--  (SoftwareFoundation.QC.QuickChickTool.Mutation.plusCopyPaste,
--   SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 1 0)]

/-!
## 명령줄 프로그램

`QuickChickCLI.lean`의 프로그램은 `runSection`과 같은 일을 하면서 결과를 예상과 비교하고, 무엇을 실행할지도 고를 수 있게
해 준다. `-s` 옵션으로 `stack` 섹션만 실행하고 `-v`로 전체 보고를 출력해 보자.

```
lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack -v
```

```
SoftwareFoundation.QC.QuickChickTool.Section.stack / base / ok
{ result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 10000 0, counts := [] }
SoftwareFoundation.QC.QuickChickTool.Section.stack / Wrong associativity / ok
{ result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
              2
              0
              ["SoftwareFoundation.QC.QuickChickTool.Exp.minus\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 0)\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 1)"],
  counts := [] }
SoftwareFoundation.QC.QuickChickTool.Section.stack / Plus-copy-paste-error / ok
{ result := SoftwareFoundation.QC.QuickChickInterface.RunResult.failed
              1
              0
              ["SoftwareFoundation.QC.QuickChickTool.Exp.plus\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 0)\n  (SoftwareFoundation.QC.QuickChickTool.Exp.num 1)"],
  counts := [] }
```

원래 코드에서는 성질이 성립하고, 평가 함수의 변이와 컴파일러의 변이에서는 모두 실패한다.

결과가 예상과 다르면 프로그램은 보고와 함께 `unexpected`를 출력하고, 종료 코드도 `0`이 아니라 `1`이 된다. 그래서
스크립트에서도 쓸 수 있다. 예를 들어 `-tests 1`을 주면 앞에서처럼 변이가 살아남는다.

```
lake env lean --run SoftwareFoundation/04_QC/QuickChickCLI.lean -s stack -tests 1
```

```
SoftwareFoundation.QC.QuickChickTool.Section.stack / base / ok
SoftwareFoundation.QC.QuickChickTool.Section.stack / Wrong associativity / unexpected
{ result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 1 0, counts := [] }
SoftwareFoundation.QC.QuickChickTool.Section.stack / Plus-copy-paste-error / unexpected
{ result := SoftwareFoundation.QC.QuickChickInterface.RunResult.passed 1 0, counts := [] }
```

나머지 옵션은 `QuickChickInterface` 장의 끝에 정리되어 있다.
-/

end SoftwareFoundation.QC.QuickChickTool
