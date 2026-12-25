import SoftwareFoundation.«01_LF».ch15_ImpCEvalFun
import SoftwareFoundation.«01_LF».ch14_ImpParser

/-!
# Lean 정의를 실행 파일로 만들기
-/

namespace LF.Extraction

open LF.Imp

/-!
## 기본적인 컴파일

가장 간단한 경우에는 Lean으로 작성한 정의에서 효율적인 프로그램을 얻는 절차가 아주 단순하다. Lean 자체가
컴파일러를 갖춘 프로그래밍 언어이므로 정의를 다른 함수형 언어로 옮기는 단계가 따로 없다. 지금까지 작성한
평범한 `def`는 이미 모두 컴파일되어 있다.

정의를 실행하는 가장 빠른 방법은 `#eval`이다. 식을 컴파일하고 에디터 안에서 바로 평가한다. `ImpCEvalFun`
장에서 작성한 단계 제한 평가기를 실행해 보자.
-/

#check LF.ImpCEvalFun.cevalStep
-- ==> LF.ImpCEvalFun.cevalStep (st : State) (c : Com) : Nat → Option State

#eval LF.ImpCEvalFun.testCeval emptyState (.seq (.assign X (.num 6)) (.assign Y (.mult (.id X) (.num 7))))
-- ==> some (6, 42, 0)

/-!
이는 `rfl`로 증명하는 것과 다르다. `rfl`에서는 Lean의 커널이 논리의 규칙에 따라 정의를 펼친다. `#eval`에서는
컴파일러가 먼저 정의를 증명과 타입이 지워진 중간 표현으로 옮기고 인터프리터가 이를 실행한다. 훨씬 빠르지만 그
결과가 증명은 아니다.

`lake build`로 모듈을 빌드하면 Lake는 컴파일한 코드를 C 파일로도 저장한다. 위치는 `.lake/build/ir` 아래다. 예를 들어
`ImpCEvalFun` 장을 빌드하면 다음 파일이 생긴다.

```
.lake/build/ir/SoftwareFoundation/01_LF/ch15_ImpCEvalFun.c
```

이 파일에는 `cevalStep`을 컴파일한 코드가 들어 있다. `cevalStep`이 직간접적으로 의존하는 정의들은 각 정의가
있는 모듈의 C 파일에 있다. 프로젝트를 빌드한 뒤 파일을 열어 보라.

컴파일러가 모든 것을 옮기지는 않는다. 증명은 결과에 영향을 주지 않으므로 지운다. `Classical.choice` 같은 공리에서
데이터를 얻는 정의에는 컴파일할 알고리즘이 없어서, `noncomputable`을 붙이지 않으면 Lean이 거부한다. 이런 정의에
관한 성질을 증명할 수는 있지만 실행할 수는 없다.
-/

private noncomputable def someBigNumber (h : ∃ n : Nat, n > 3) : Nat := Classical.choose h

example (h : ∃ n : Nat, n > 3) : someBigNumber h > 3 := Classical.choose_spec h

/-!
## 특정 정의의 컴파일 방식 지정하기

컴파일러가 귀납적 정의를 곧이곧대로 따른다면 쓸 수 없을 만큼 느린 프로그램이 많을 것이다. `Nat`은 `succ`를 줄줄이
이은 사슬이 되고, 두 수를 더하려면 사슬을 따라가야 한다. 그래서 컴파일러는 몇몇 타입과 함수에 더 나은 표현을 쓴다.

  - `Bool` 같은 열거형은 작은 기계 정수가 된다. `Day`처럼 직접 정의한 열거형도 마찬가지다.
  - `Nat`은 값이 작으면 기계어 한 워드에 담기고, 크면 임의 정밀도 정수가 된다.
  - `Nat.add`, `Nat.mul` 같은 함수는 Lean 런타임 시스템의 연산으로 대체된다.

예를 들어 `def add3 (n : Nat) : Nat := n + 3`에서 Lean이 생성하는 C 코드는 다음과 같다.

```
LEAN_EXPORT lean_object* l_add3(lean_object* v_n_1_){
_start:
{
lean_object* v___x_2_; lean_object* v___x_3_;
v___x_2_ = lean_unsigned_to_nat(3u);
v___x_3_ = lean_nat_add(v_n_1_, v___x_2_);
return v___x_3_;
}
}
```

직접 작성한 함수에도 이런 대체를 지정할 수 있다. 라이브러리는 속성 `@[extern "lean_nat_add"]`로 `Nat.add`를 C 함수
`lean_nat_add`에 연결한다. 대신 실행할 코드를 Lean으로 작성할 때는 `@[implemented_by g]`를 쓴다. 논리에서는 함수의
원래 정의를 그대로 쓰고, 컴파일된 코드에서는 `g`를 호출한다.

중요하다. 이렇게 지정한 대체가 의미에 맞는지 확인하는 일은 전적으로 _여러분의 책임_이다. 예를 들어 `Nat`의 뺄셈을
정수 뺄셈으로 구현하고 싶을 수 있다. 하지만 그렇게 하면 심각한 혼란이 생길 수 있다. 이유가 무엇일까?
-/

example : (2 : Nat) - 5 = 0 := rfl
example : (2 : Int) - 5 = -3 := rfl

private def integerMinus (n m : Nat) : Nat := ((n : Int) - (m : Int)).natAbs

@[implemented_by integerMinus]
private def myMinus : Nat → Nat → Nat
  | n, 0 => n
  | 0, _ + 1 => 0
  | n + 1, m + 1 => myMinus n m

#eval myMinus 7 3
-- ==> 4

example : myMinus 2 3 = 0 := rfl

#eval myMinus 2 3
-- ==> 1

/-!
이제 `myMinus 2 3`의 값이 논리와 컴파일된 코드에서 서로 다른데도 Lean은 아무 불평을 하지 않는다. 보통의 증명은
영향을 받지 않는다. 커널은 대체 구현을 들여다보지 않기 때문이다. 하지만 `ImpParser`에서 파서를 테스트할 때 쓴
`native_decide` 전술은 컴파일된 코드의 결과를 믿는다. 그래서 거짓인 명제를 ‘증명’할 수 있게 된다.
-/

example : myMinus 2 3 = 1 := by native_decide

/-!
그래서 `native_decide`는 컴파일러를 믿었다는 사실을 별도의 공리로 남긴다. 이름이 있는 정리라면 `#print axioms`로 볼
수 있다.

더 안전한 방법도 있다. `@[csimp]`는 두 함수가 같다는 정리에 붙이는 속성으로, 첫 번째 함수 대신 두 번째 함수를
쓰라고 컴파일러에 알려 준다. 등식을 증명해야 하므로 위와 같은 잘못된 대체는 할 수 없다.
-/

private def slowMinus : Nat → Nat → Nat
  | n, 0 => n
  | 0, _ + 1 => 0
  | n + 1, m + 1 => slowMinus n m

@[csimp]
private theorem slowMinus_eq_sub : @slowMinus = @Nat.sub := by
  funext n m
  induction n generalizing m with
  | zero => cases m <;> simp [slowMinus]
  | succ n ih =>
    cases m with
    | zero => rfl
    | succ m => simp [slowMinus, ih]

#eval slowMinus 1000000000 999999999
-- ==> 1

/-!
증명에 나온 `funext`는 모든 인수에서 값이 같은 두 함수는 같다는 원리이고, `generalizing m`은 귀납 가설을 모든 `m`에
대해 쓸 수 있게 한다.
-/

/-!
## 전체 예제

작성한 평가기로 Imp 프로그램을 실행하려면 두 가지만 추가하면 된다. 하나는 평가기를 `ImpParser`의 파서와 연결하는
함수이고, 다른 하나는 이 함수를 호출해 결과를 출력하는 짧은 드라이버 프로그램이다.

이 함수는 소스 텍스트를 파싱하고 주어진 연료로 프로그램을 실행한다. 결과는 세 가지다. 텍스트가 올바른 프로그램이
아니면 `.error message`, 연료가 떨어졌으면 `.ok none`, 프로그램이 상태 `st`에서 멈췄으면 `.ok (some st)`가 나온다.
-/

/-- Lean은 실행 가능한 정의를 직접 컴파일한다. 입력 프로그램을 파싱하고
    주어진 연료로 실행하면 변수 이름으로 조회할 수 있는 최종 상태를 얻는다. -/
def runImp (source : String) (fuel : Nat) : Except String (Option State) := do
  let program ← LF.ImpParser.parse source
  return LF.ImpCEvalFun.cevalStep emptyState program fuel

/-!
상태는 함수이므로 Lean이 그대로 출력할 수 없다. 편의상 최종 상태에서 두 변수의 값만 확인한다. 우리가 만든 파서는
소문자로 된 변수 이름만 받아들인다.
-/

#eval (runImp "x := 7; y := x * 2" 1000).map (·.map fun st => (st "x", st "y"))
-- ==> Except.ok (some (7, 14))

#eval (runImp "while true do skip end" 1000).map (·.map fun st => (st "x", st "y"))
-- ==> Except.ok none

#eval (runImp "true" 1000).map (·.map fun st => (st "x", st "y"))
-- ==> Except.error "Expecting a command"

/-!
다음 함수는 한 번 실행한 결과를 네 변수의 최종 값과 함께 출력하고, `driverExamples`는 여러 프로그램을 차례로 실행한다.
-/

/-- 파싱 오류, 연료 소진, 최종 상태를 구별해 출력한다. -/
def driver (source : String) (fuel : Nat := 1000) : IO Unit := do
  IO.println s!"Program: {source}"
  match runImp source fuel with
  | .error message => IO.println s!"Syntax error: {message}"
  | .ok none => IO.println s!"Still running after {fuel} steps"
  | .ok (some state) =>
      let cells := ["w", "x", "y", "z"].map (fun x => toString (state x))
      IO.println ("Result: [" ++ String.intercalate " " cells ++ " ...]")

def driverExamples : IO Unit := do
  for program in ["x:=1 ; y:=2", "true", "skip", "skip;skip", "while true do skip end",
      "x:=3", "x:=3; while 0<=x do skip end", "x:=3; while 1<=x do y:=y+1; x:=x-1 end"] do
    driver program

#eval driverExamples
-- ==> Program: x:=1 ; y:=2
--     Result: [0 1 2 0 ...]
--     Program: true
--     Syntax error: Expecting a command
--     Program: skip
--     Result: [0 0 0 0 ...]
--     Program: skip;skip
--     Result: [0 0 0 0 ...]
--     Program: while true do skip end
--     Still running after 1000 steps
--     Program: x:=3
--     Result: [0 3 0 0 ...]
--     Program: x:=3; while 0<=x do skip end
--     Still running after 1000 steps
--     Program: x:=3; while 1<=x do y:=y+1; x:=x-1 end
--     Result: [0 0 3 0 ...]

/-!
이제 이를 독립된 프로그램으로 만들어 보자. 모든 실행 파일에는 `IO Unit` 타입의 `main` 함수가 있어야 한다. 명령줄
인수를 받거나 종료 코드를 반환하는 형태도 있다. `lakefile.toml` 옆에 `Driver.lean` 파일을 만들고 다음 내용을 넣는다.

```
import SoftwareFoundation.«01_LF».ch16_Extraction

def test (source : String) : IO Unit := do
  IO.println source
  match LF.Extraction.runImp source 1000 with
  | .error message => IO.println s!"  syntax error: {message}"
  | .ok none => IO.println "  still running after 1000 steps"
  | .ok (some st) =>
    IO.println s!"  w={st "w"} x={st "x"} y={st "y"} z={st "z"}"

def main : IO Unit := do
  test "true"
  test "skip"
  test "x := 7; y := x * 2"
  test "w := 3; x := w; while ~(x = 0) do y := y + w; x := x - 1 end"
  test "while true do skip end"
```

가장 간단한 방법은 실행 파일을 만들지 않고 인터프리터로 실행하는 것이다. 먼저
`lake build SoftwareFoundation/01_LF.lean`을 실행해 이 장을 컴파일해 둔다.

```
lake env lean --run Driver.lean
```

출력은 다음과 같다.

```
true
  syntax error: Expecting a command
skip
  w=0 x=0 y=0 z=0
x := 7; y := x * 2
  w=0 x=7 y=14 z=0
w := 3; x := w; while ~(x = 0) do y := y + w; x := x - 1 end
  w=3 x=0 y=9 z=0
while true do skip end
  still running after 1000 steps
```

진짜 실행 파일을 얻으려면 `lakefile.toml` 끝에 다음을 추가하고

```
[[lean_exe]]
name = "impdriver"
root = "Driver"
```

다음 명령으로 빌드해서 실행한다.

```
lake exe impdriver
```

Lake는 생성된 C 파일들을 컴파일하고 Lean 런타임 시스템과 링크해 `.lake/build/bin/impdriver`를 만든다.

여기서 한 가지 뜻밖의 일이 생길 수 있다. 프로그램이 `INTERNAL PANIC: executed 'sorry'`라는 메시지를 내고 바로 멈춘다면,
불러온 모듈에 아직 풀지 않은 연습문제가 있는 것이다. `Imp`의 `pupToN`이나 `ImpCEvalFun`의 `peven`처럼 함수가 아닌 상수는
아무도 쓰지 않더라도 실행 파일이 시작할 때 계산되고, `sorry`를 계산하면 프로그램이 중단된다. 이 두 정의를 채우면 실행
파일도 위와 같은 결과를 출력한다.
-/

/-!
## 논의

정리 `ceval_and_cevalStep_coincide`는 `cevalStep` 함수와 `CEval` 관계가 적절한 의미에서 같은 동작을 한다는 내용이다.
따라서 이 정리가 의존하는 연습문제 `cevalStep_complete`까지 풀고 나면 컴파일한 프로그램을 _검증된_ Imp 인터프리터로 볼
수 있다. 물론 파서에 관해서는 아무것도 증명하지 않았으므로 사용 중인 파서까지 검증된 것은 아니다.

그러므로 성공한 실행에 관해 할 수 있는 말은 파서의 결과를 전제로 한다. `runImp`가 상태를 반환했다면 파서가 텍스트를 어떤
프로그램으로 받아들인 것이고, 그 프로그램을 평가하면 실제로 그 상태가 된다. 이 방향에는 이미 증명한 `cevalStep_sound`만
있으면 된다.
-/

theorem runImp_sound {source : String} {fuel : Nat} {out : State}
    (h : runImp source fuel = .ok (some out)) :
    ∃ program, LF.ImpParser.parse source = .ok program ∧ CEval program emptyState out := by
  cases hp : LF.ImpParser.parse source with
  | error msg => rw [runImp, hp] at h; cases h
  | ok program =>
    refine ⟨program, rfl, LF.ImpCEvalFun.cevalStep_sound (fuel := fuel) ?_⟩
    rw [runImp, hp] at h
    exact Except.ok.inj h

/-!
그 밖에 무엇을 믿고 있는지도 분명히 해 두자. 정리는 Lean의 논리 안에 있는 `cevalStep`의 정의에 관한 것이며 커널이
검사한다. 실행 파일이 그 정의대로 계산한다는 점은 여기에 더해 Lean 컴파일러, `Nat` 연산 등에 쓰이는 대체 구현, 런타임
시스템, C 컴파일러를 믿어야 성립한다.
-/

/-!
## 더 알아보기

검증한 프로그램에서 효율적인 프로그램을 얻는 문제는 _Software Foundations_ 3권 _Verified Functional Algorithms_의
`Extract` 장에서 다시 다룬다. Lean의 컴파일러와 `#eval`, 이 장에 나온 속성에 관한 자세한 내용은 Lean Language
Reference(https://lean-lang.org/doc/reference/latest/)의 “Run-Time Code” 장에서 볼 수 있다.
-/

end LF.Extraction
