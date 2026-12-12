import SoftwareFoundation.«01_LF».ch15_ImpCEvalFun
import SoftwareFoundation.«01_LF».ch14_ImpParser

namespace LF.Extraction

-- (** * Extraction: Extracting OCaml from Rocq *)
-- * Extraction: Rocq에서 OCaml 코드 추출하기
--
-- (* ################################################################# *)
-- (** * Basic Extraction *)
-- * 기본적인 코드 추출
--
-- (** In its simplest form, extracting an efficient program from one
--     written in Rocq is completely straightforward.
-- 가장 간단한 경우에는 Rocq로 작성한 프로그램에서 효율적인 프로그램을 추출하는 절차가 아주
-- 단순하다.
--
--     First we say what language we want to extract into.  Options are
--     OCaml (the most mature), Haskell (mostly works), and Scheme (a bit
--     out of date). *)
-- 먼저 어느 언어로 추출할지 지정한다. 지원이 가장 성숙한 OCaml, 대체로 잘 동작하는 Haskell, 다소
-- 오래된 Scheme 중에서 선택할 수 있다.
--
-- From Stdlib Require Extraction.
-- Set Extraction Output Directory ".".
-- Extraction Language OCaml.

/- Lean은 실행할 정의를 Lean 모듈에서 바로 컴파일한다. C 소스가 필요하면
   이 프로젝트에서 다음과 같이 모듈을 지정한다.

       lake env lean -c Extraction.c SoftwareFoundation/01_LF/ch16_Extraction.lean

   생성된 C 파일은 Lean 런타임과 가져온 모듈에 연결된다. -/
--
-- (** Now we load up the Rocq environment with some definitions, either
--     directly or by importing them from other modules. *)
-- 그런 다음 필요한 정의를 직접 작성하거나 다른 모듈에서 가져와 Rocq 환경에 불러온다.
--
-- Set Warnings "-notation-overridden,-notation-incompatible-prefix".
-- From Stdlib Require Import Arith.
-- From Stdlib Require Import Init.Nat.
-- From Stdlib Require Import EqNat.
-- From LF Require Import ImpCEvalFun.
--
-- (** Finally, we tell Rocq the name of a definition to extract and the
--     name of a file to put the extracted code into. *)
-- 마지막으로 추출할 정의의 이름과 추출한 코드를 저장할 파일의 이름을 Rocq에 알려 준다.
--
-- Extraction "imp1.ml" ceval_step.

#check LF.ImpCEvalFun.cevalStep
--
-- (** When Rocq processes this command, it generates a file [imp1.ml]
--     containing an extracted version of [ceval_step], together with
--     everything that it recursively depends on.  Compile the present
--     [.v] file and have a look at [imp1.ml] now. *)
-- 이 명령을 처리하면 Rocq는 [ceval_step]과 그 함수가 직간접적으로 의존하는 모든 정의를 추출해
-- [imp1.ml] 파일에 저장한다. 지금 이 [.v] 파일을 컴파일한 뒤 [imp1.ml]을 열어 보라.
--
-- (* ################################################################# *)
-- (** * Controlling Extraction of Specific Types *)
-- * 특정 타입의 추출 방식 지정하기
--
-- (** We can tell Rocq to extract certain [Inductive] definitions to
--     specific OCaml types.  For each one, we must say
-- 특정 [Inductive] 정의를 원하는 OCaml 타입으로 추출하도록 Rocq에 알려 줄 수 있다. 각 정의마다
-- 다음 두 가지를 지정한다.
--       - how the Rocq type itself should be represented in OCaml, and
-- - Rocq 타입 자체를 OCaml에서 어떻게 표현할지
--       - how each constructor should be translated. *)
-- - 각 생성자를 어떻게 옮길지
--
-- Extract Inductive bool => "bool" [ "true" "false" ].
--
-- (** Also, for non-enumeration types (where the constructors take
--     arguments), we give an OCaml expression that can be used as a
--     "recursor" over elements of the type.  (Think Church numerals.) *)
-- 열거형이 아닌 타입, 즉 생성자가 인자를 받는 타입에는 원소에 대한 ‘재귀자’로 쓸 OCaml 식도
-- 제공한다. 처치 수를 떠올려 보라.
--
-- Extract Inductive nat => "int"
--   [ "0" "(fun x -> x + 1)" ]
--   "(fun zero succ n ->
--       if n=0 then zero () else succ (n-1))".
--
-- (** We can also extract defined constants to specific OCaml terms or
--     operators. *)
-- 이미 정의한 상수도 특정 OCaml 항이나 연산자로 추출할 수 있다.
--
-- Extract Constant plus => "( + )".
-- Extract Constant mult => "( * )".
-- Extract Constant eqb => "( = )".
--
-- (** Important: It is entirely _your responsibility_ to make sure that
--     the translations you're proving make sense.  For example, it might
--     be tempting to include this one
-- 중요하다. 지정한 변환이 의미에 맞는지 확인하는 일은 전적으로 _여러분의 책임_이다. 예를 들어 아래
-- 변환을 넣고 싶을 수 있다.
--
--       Extract Constant minus => "( - )".
--
--     but doing so could lead to serious confusion!  (Why?)
-- 하지만 이 변환을 넣으면 심각한 혼란이 생길 수 있다. 이유가 무엇일까?
-- *)
--
-- Extraction "imp2.ml" ceval_step.

/- Lean 컴파일러는 `Nat`과 `Bool`의 실행 표현을 제공한다. 자연수 뺄셈을
   부호 있는 정수 뺄셈으로 대체하면 아래 두 계산의 차이가 드러난다. -/
example : (2 : Nat) - 5 = 0 := rfl
example : (2 : Int) - 5 = -3 := rfl
--
-- (** Have a look at the file [imp2.ml].  Notice how the fundamental
--     definitions have changed from [imp1.ml]. *)
-- [imp2.ml]을 열고 [imp1.ml]과 비교해 기본 정의가 어떻게 달라졌는지 살펴보라.
--
-- (* ################################################################# *)
-- (** * A Complete Example *)
-- * 전체 예제
--
-- (** To use our extracted evaluator to run Imp programs, all we need to
--     add is a tiny driver program that calls the evaluator and prints
--     out the result.
-- 추출한 평가기로 Imp 프로그램을 실행하려면 평가기를 호출하고 결과를 출력하는 짧은 드라이버
-- 프로그램만 추가하면 된다.
--
--     For simplicity, we'll print results by dumping out the first four
--     memory locations in the final state.
-- 편의상 최종 상태의 처음 네 메모리 위치에 저장된 값을 출력해 결과를 확인한다.
--
--     Also, to make it easier to type in examples, let's extract a
--     parser from the [ImpParser] Rocq module.  To do this, we first need
--     to set up the right correspondence between Rocq strings and lists
--     of OCaml characters. *)
-- 예제를 쉽게 입력할 수 있도록 [ImpParser] Rocq 모듈에서 파서도 추출하자. 먼저 Rocq 문자열과 OCaml
-- 문자 리스트 사이의 대응을 올바르게 설정해야 한다.
--
-- From Stdlib Require Import ExtrOcamlBasic.
-- From Stdlib Require Import ExtrOcamlString.
--
-- (** We also need one more variant of booleans. *)
-- 불리언의 다른 형태 하나도 더 필요하다.
--
-- Extract Inductive sumbool => "bool" ["true" "false"].
--
-- (** The extraction is the same as always. *)
-- 추출 방법은 앞에서와 같다.
--
-- From LF Require Import Imp.
-- From LF Require Import ImpParser.
--
-- From LF Require Import Maps.
-- Extraction "imp.ml" empty_st ceval_step parse.
--
open LF.Imp

/-- Lean은 실행 가능한 정의를 직접 컴파일한다. 입력 프로그램을 파싱하고
    주어진 연료로 실행하면 변수 이름으로 조회할 수 있는 최종 상태를 얻는다. -/
def runImp (source : String) (fuel : Nat) : Except String (Option State) :=
  match LF.ImpParser.parse source with
  | .error msg => .error msg
  | .ok program => .ok (LF.ImpCEvalFun.cevalStep emptyState program fuel)

-- (** Now let's run our generated Imp evaluator.  First, have a look at
--     [impdriver.ml].  (This was written by hand, not extracted.)
-- 이제 생성한 Imp 평가기를 실행해 보자. 먼저 [impdriver.ml]을 열어 보라. 이 파일은 추출한 코드가
-- 아니라 직접 작성한 코드다.
--
--     Next, compile the driver together with the extracted code and
--     execute it, as follows.
-- 다음과 같이 드라이버와 추출한 코드를 함께 컴파일한 뒤 실행한다.
--
--         ocamlc -w -20 -w -26 -o impdriver imp.mli imp.ml impdriver.ml
--         ./impdriver
--
--     (The [-w] flags to [ocamlc] are just there to suppress a few
--     spurious warnings.) *)
-- ([ocamlc]에 전달한 [-w] 옵션은 불필요한 경고 몇 개를 숨긴다.)
--
-- (* ################################################################# *)
/-- 배포본의 `impdriver.ml`처럼 파싱 오류, 연료 소진, 최종 상태를 구별한다. -/
def driver (source : String) (fuel : Nat := 1000) : IO Unit := do
  IO.println s!"Program: {source}"
  match runImp source fuel with
  | .error message => IO.println s!"Syntax error: {message}"
  | .ok none => IO.println s!"Still running after {fuel} steps"
  | .ok (some state) =>
      let cells := ["w", "x", "y", "z"].map (fun x => toString (state x))
      IO.println ("Result: [" ++ String.intercalate " " cells ++ " ...]")

/-- 원본 드라이버에서 차례로 실행하는 프로그램. -/
def driverExamples : IO Unit := do
  for program in ["x:=1 ; y:=2", "true", "skip", "skip;skip", "while true do skip end",
      "x:=3", "x:=3; while 0<=x do skip end", "x:=3; while 1<=x do y:=y+1; x:=x-1 end"] do
    driver program

-- (** * Discussion *)
-- * 논의
--
-- (** Since we've proved that the [ceval_step] function behaves the same
--     as the [ceval] relation in an appropriate sense, the extracted
--     program can be viewed as a _certified_ Imp interpreter.  Of
--     course, the parser we're using is not certified, since we didn't
--     prove anything about it! *)
-- [ceval_step] 함수와 [ceval] 관계가 적절한 의미에서 같은 동작을 한다는 것을 증명했으므로 추출한
-- 프로그램을 _검증된_ Imp 인터프리터로 볼 수 있다. 물론 파서에 관해서는 아무것도 증명하지
-- 않았으므로 사용 중인 파서까지 검증된 것은 아니다.
--
-- (* ################################################################# *)
/-- 성공한 드라이버의 결과는 파서가 돌려준 Imp 명령에 대한 평가 유도다. -/
theorem runImp_sound {source : String} {fuel : Nat} {out : State}
    (h : runImp source fuel = .ok (some out)) :
    ∃ program, LF.ImpParser.parse source = .ok program ∧ CEval program emptyState out := by
  cases hp : LF.ImpParser.parse source with
  | error msg => simp [runImp, hp] at h
  | ok program =>
    refine ⟨program, rfl, LF.ImpCEvalFun.cevalStep_sound (fuel := fuel) ?_⟩
    simpa [runImp, hp] using h

-- (** * Going Further *)
-- * 더 알아보기
--
-- (** Further details about extraction can be found in the Extract
--     chapter in _Verified Functional Algorithms_ (_Software
--     Foundations_ volume 3). *)
-- 추출에 대한 자세한 내용은 _Software Foundations_ 3권 _Verified Functional Algorithms_의 Extract
-- 장에서 다룬다.
--
-- (* 2026-08-24 09:55 *)

end LF.Extraction
