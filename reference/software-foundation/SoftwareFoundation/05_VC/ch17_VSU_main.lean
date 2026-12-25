import SoftwareFoundation.«05_VC».ch10_VSU_intro
import SoftwareFoundation.«05_VC».ch15_VSU_triang
import SoftwareFoundation.«05_VC».ch14_VSU_stack
import SoftwareFoundation.«05_VC».ch16_VSU_stdlib

/-!
# 모든 단위를 하나로 링크하기

이 장에서는 `main` 함수를 다루고 모든 단위를 링크하는 방법도 보여 준다. 이름 목록을 링크하는 일은 계산이고, 정확성 증명을 링크하는
일은 한 정리를 다른 정리에 적용하는 것이다. 그 결과는 모듈을 합성한 Lean _모델_에 관한 문장이다. 링커가 만들어 낼 C 프로그램을
검증한 것은 아니다.

## C 프로그램

```c
#include "triang2.h"
int main(void) { return triang(10); }
```

## 전역 변수와 main 함수

C를 위한 분리 논리에서 `main` 함수는 특별하다. 이 함수의 사전조건에는 _모든_ 모듈의 전역 변수가 _전부_ 들어간다. 이번
예제(stdlib/stack/triang/main)에서는 어떤 모듈에도 전역 변수가 없어 이 차이가 잘 드러나지 않는다. 일반적으로 각 모듈에는 `extern`
또는 `static` 전역 변수가 있다. 이 변수들은 명시적으로 초기화되거나 기본값 0으로 초기화된다. 분리 논리로 말하면 이 변수들이
프로그램이 처음에 점유하는 메모리 영역(footprint)을 이룬다.

각 모듈, 즉 각 `.c` 파일이나 단위는 전역 변수 중 일부를 내부 표현을 감춘 비공개 상태로 관리할 수 있다. 클라이언트는 APD의 추상
술어를 통해 이 상태를 가리킨다. `memMgr`가 바로 그런 술어다. malloc/free 시스템이 가용 목록을 관리하는 데 쓰는 자료구조를
추상화한다. 그래서 `p = malloc(n)`을 호출하면 가용 목록이 바뀌었는데도 `M.memMgr`가 다시 `M.memMgr`가 된다(`ch13_Spec_stdlib`의
`mallocSpec` 참조).

`main`은 구체적인 초깃값에서 시작하지만 그 증명은 모듈들의 추상 술어에서 시작하고 싶다. 그래서 각 단위는 앞의 것을 뒤의 것으로
바꾸는 보조정리를 제공해야 한다. 그 자명한 예가 앞 장에서 본 `ExternalLibrary`의 필드 `initialize`다.
-/

namespace VC.VSU_main

/-!
## 인터페이스 링크하기

이름부터 시작하자. `ch10_VSU_intro`에서는 모듈을 가져오는 함수, 공개하는 함수, 비공개 함수로 기술했다. 여기에 목록 하나를 더한다.
`Component`에는 다음 항목이 있다.

  - `externs`: C 프로그램 전체의 외부에 있는 함수. 시스템 호출이나 어셈블리 함수가 그 예다. 이들에 부여하는 명세는 _가정_이다. 이런
    가정을 증명하는 방법은 Mansky 외의 2020년 논문 “Connecting Higher-Order Separation Logic to a First-Order Outside World”를
    참고하자.
  - `imports`: _이_ 모듈 밖에 있지만 다른 단위가 제공하는 함수. 각 함수의 명세를 가정한다.
  - `exports`: 이 모듈이 외부에 공개하는 함수. 명세는 증명으로 보장한다.
  - `privateFunctions`: 모듈의 _내부_ 함수. 다른 모듈에서 쓰지 않으므로 명세를 공개할 필요가 없다. 공개 함수에 관한 증명을
    뒷받침하는 데만 쓰인다.
-/

structure Component extends VC.VSU_intro.Module where
  externs : List VC.VSU_intro.Function

def stackComponent : Component := { VC.VSU_intro.stack with externs := [] }
def triangComponent : Component := { VC.VSU_intro.triang with externs := [] }

/-!
`stdlib.c` 모듈은 특이하다. `malloc`, `free`, `exit`가 `externs`에도 있고 `exports`에도 있다. 이 함수들은 C 프로그램 안에 구현되어
있지 않다. 그러나 `stdlib.c`가 이들을 다시 공개하면 스택 모듈 같은 클라이언트는 이 차이를 모른 채 일반적인 가져오는 함수처럼
사용한다.
-/

def stdlibComponent : Component :=
  { VC.VSU_intro.stdlib with externs := [.malloc, .free, .exit] }

/-!
두 컴포넌트를 링크하면, 결과의 `imports`는 두 `imports`를 합친 뒤 둘 중 하나에 정의되어 있거나 외부 함수로 등록된 것을 _제외한_
목록이다. `exports`는 두 `exports`를 합친 것이다.
-/

def Component.defined (c : Component) : List VC.VSU_intro.Function :=
  c.exports ++ c.privateFunctions ++ c.externs

def link (a b : Component) : Component where
  externs := a.externs ++ b.externs
  imports := (a.imports ++ b.imports).eraseDups.filter (· ∉ a.defined ++ b.defined)
  exports := a.exports ++ b.exports
  privateFunctions := a.privateFunctions ++ b.privateFunctions

/-!
스택과 triang 컴포넌트를 링크하자. triang은 `newstack`, `push`, `pop`을 가져오지만, 이 함수들은 stack이 제공하므로 결과의
`imports`에는 남지 않는다.
-/

def stackTriang₁ : Component := link stackComponent triangComponent

example : stackTriang₁.externs = [] := by decide
example : stackTriang₁.imports = [.malloc, .free, .exit] := by decide
example : stackTriang₁.exports = [.newstack, .push, .pop, .triang] := by decide

/-!
### 공개 함수를 비공개로 바꾸기

stack+triang을 하나의 모듈로 본다면 클라이언트에는 무엇을 보여 줘야 할까? 클라이언트는 `main2.c`다. `main()`이 어떤 함수를
호출하는지 생각해 보자. 클라이언트가 하려는 일은 N의 삼각수를 구하는 것이므로 `triang`만 공개하면 된다. `newstack`, `push`, `pop`은
`triang`의 구현을 뒷받침하는 데만 쓰인다.

`triang`만 공개하는 컴포넌트를 만들려면 `stackTriang₁`에서 시작해 클라이언트에게 숨길 함수 세 개를 비공개로 바꾼다.
-/

def privatizeExports (c : Component) (names : List VC.VSU_intro.Function) : Component :=
  { c with
    exports := c.exports.filter (· ∉ names)
    privateFunctions := c.privateFunctions ++ names }

def stackTriang : Component := privatizeExports stackTriang₁ [.newstack, .push, .pop]

example : stackTriang.exports = [.triang] := by decide

/-!
### 프로그램의 핵심부

다음으로 라이브러리와 링크하면서 라이브러리의 함수도 함께 숨긴다.
-/

def core : Component :=
  privatizeExports (link stackTriang stdlibComponent) [.malloc, .free, .exit]

example : core.externs = [.malloc, .free, .exit] := by decide
example : core.imports = [] := by decide
example : core.exports = [.triang] := by decide

/-!
이 결과를 핵심부(core)라고 부르는 이유가 있다. `main()`을 제외한 모든 부분이 여기에 들어간다. 가져오는 함수가 없으므로 외부 함수를
빼면 닫혀 있고, 공개하는 함수는 `main`이 가져오는 함수와 정확히 일치한다.
-/

example : core.exports = VC.VSU_intro.mainModule.imports := by decide

/-!
`main()`은 별도로 다뤄야 한다. 다른 모듈의 전역 변수까지 포함해 모든 전역 변수의 초깃값을 받는 함수이기 때문이다. 분리 논리에서
전역 변수를 계산하는 방식에서 나온 특징이다. 따라서 먼저 `main`을 제외한 모든 부분으로 핵심부를 만들고, 이어서 `main`까지 포함한
전체 프로그램을 만든다.

## 리스트 위의 main 함수

이 예에서 `main`의 사후조건은 열 번째 삼각수를 반환한다는 것이다. 스택을 리스트로 본 `ch15_VSU_triang`의 모델부터 시작하자.
-/

def mainSpec (result : Nat) : Prop := result = 55

def main : Option Nat := VC.VSU_triang.triang 10

/-!
### 연습문제 (body_main)

이 모델이 `mainSpec`을 만족함을 증명하자. `triang`의 정의는 펼치지 않는다. `triang`에 대해 알아야 할 것은 정리 `triangResult`에 있다.
-/

theorem bodyMain : ∀ result, main = some result → mainSpec result := by
  sorry

/-!
## 인터페이스 위의 main 함수

이제 힙이 있는 모델이다. `main`의 본문에는 `triang(10)`을 반환하는 식 하나만 있다. `triangRun`과 마찬가지로 스택 함수의 동작 `ops`를
매개변수로 받는다.
-/

open VC.Spec_stdlib VC.Spec_stack VC.VSU_stack VC.VSU_triang
variable {H : Type} {m : Memory H}

def linkedMain (ops : StackCalls H) : Returns H Int := triangRun ops 10

/-!
### 명세

사전조건은 전역 초기화가 `memMgr`를 성립시킨 뒤의 상태다. 사후조건은 결과만 다룬다. 힙에 대해서는 아무 말도 하지 않으므로 누수를
허용한다.
-/

def linkedMainSpec (M : MallocFreeAPD m) : Contract H Int where
  pre := M.memMgr
  post := fun r _ => r = 55

/-!
### 모델의 정확성

첫 번째 버전은 `bodyTriangReturns`를 사용한다. 그래서 빈 스택을 버려도 된다는 전제가 필요하다.
-/

theorem linkedMainCorrect (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (stack : Implements ops (stackASI M S)) (empty : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) :
    CorrectReturn (linkedMain ops) (linkedMainSpec M) := by
  intro h r h' initial steps
  have result := (bodyTriangReturns M S ops stack empty empLeft 10 initial steps).1
  exact result.trans (by decide)

/-!
외부 라이브러리가 있으면 `initialize` 덕분에 빈 힙, 곧 전역 변수가 없는 프로그램의 초기 상태에서 시작할 수 있다.
-/

theorem externalMainReturns (library : VC.VSU_stdlib.ExternalLibrary m)
    (S : StackAPD m) (ops : StackCalls H)
    (stack : Implements ops (stackASI library.M S)) (empty : EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h) {h h' : H} {r : Int}
    (initial : m.emp h) (steps : linkedMain ops h r h') : r = 55 :=
  linkedMainCorrect library.M S ops stack empty empLeft h r h' (library.initialize h initial) steps

/-!
`ch15_VSU_triang`에서 보았듯이 `stack2.c`가 쓰는 표현에서는 전제 `empty`가 성립하지 않는다. `main`의 사후조건은 힙을 언급하지
않으므로 대신 `triangLeaky`를 쓸 수 있고, 그러면 이 전제가 사라진다.
-/

theorem linkedMainLeaky (M : MallocFreeAPD m) (S : StackAPD m) (ops : StackCalls H)
    (stack : Implements ops (stackASI M S)) :
    CorrectReturn (linkedMain ops) (linkedMainSpec M) := by
  intro h r h' initial steps
  have result := (triangLeaky M S ops stack 10 h r h' initial steps).1
  exact result.trans (by decide)

/-!
## 전체 프로그램

`linkedMainLeaky`에서 추상 술어 `M`과 `S`, 연산 `ops`는 아직 매개변수다. 프로그램 전체를 링크한다는 것은 이 자리에 실제 값을 넣는
일이다.

  - `S`에는 `ch14_VSU_stack`에서 정의한 표현 `STACK M f model.fields`를 넣는다.
  - `ops`에는 `ch14_VSU_stack`의 함수 본문인 `stackCalls lib.imports f acc`를 넣는다. 이 본문들이 라이브러리를 호출한다.
  - `M`은 라이브러리에서 온다.

이 일을 여러 라이브러리에 대해 하고 싶으므로 먼저 라이브러리가 무엇을 제공해야 하는지 정한다.

  - 추상 술어 `M`.
  - 전역 변수의 초깃값이 차지하는 힙 `initial`과, 이 힙이 메모리 관리자의 올바른 상태라는 보조정리 `initialize`.
  - 라이브러리의 함수들과, 이들이 모든 프레임에서 ASI를 만족한다는 사실.
-/

structure LinkedLibrary (m : Memory H) where
  M : MallocFreeAPD m
  initial : Assertion H
  «initialize» : Entails initial M.memMgr
  imports : StackImports H
  correct : ImportsCorrect m imports (mallocFreeASI M)

/-!
전체 프로그램은 라이브러리 전역 변수의 초깃값에서 시작해 55를 반환한다. 증명은 적용을 이어 나가는 것이다. `lib.correct`가
`stackVSU`의 가정을 충족하고, `stackVSU`가 `linkedMainLeaky`의 가정을 충족하며, `lib.initialize`가 그 사전조건을 충족한다.
-/

theorem wholeProgram (lib : LinkedLibrary m) {f : Fields H} {acc : FieldAccess H}
    (model : StackModel m f acc) :
    CorrectReturn (linkedMain (stackCalls lib.imports f acc))
      ⟨lib.initial, fun r _ => r = 55⟩ := by
  intro h r h' initial steps
  exact linkedMainLeaky lib.M (STACK lib.M f model.fields) (stackCalls lib.imports f acc)
    (stackVSU model lib.M lib.imports lib.correct) h r h' (lib.initialize h initial) steps

/-!
이 문장이 언급하지 _않는_ 것을 살펴보자. `listrep`도, 루프의 비공개 명세도, `surelyMallocSpec`도 나오지 않는다. 증명에서 쓰였을 뿐
밖으로 드러나지 않는다.

`lib` 자리에는 `ch16_VSU_stdlib`의 외부 라이브러리를 넣을 수 있다. 그 구조체에 있는 세 사실에는 프레임이 없으므로 프레임을 포함한
사실은 따로 가정해야 한다.
-/

def externalImports (library : VC.VSU_stdlib.ExternalLibrary m) : StackImports H :=
  ⟨library.malloc, library.free, library.exit⟩

def linkExternal (library : VC.VSU_stdlib.ExternalLibrary m)
    (framed : ImportsCorrect m (externalImports library) (mallocFreeASI library.M)) :
    LinkedLibrary m where
  M := library.M
  initial := m.emp
  «initialize» := library.initialize
  imports := externalImports library
  correct := framed

example (library : VC.VSU_stdlib.ExternalLibrary m)
    (framed : ImportsCorrect m (externalImports library) (mallocFreeASI library.M))
    {f : Fields H} {acc : FieldAccess H} (model : StackModel m f acc)
    (h h' : H) (r : Int) (initial : m.emp h)
    (steps : linkedMain (stackCalls (externalImports library) f acc) h r h') : r = 55 :=
  wholeProgram (linkExternal library framed) model h r h' initial steps

/-!
`wholeProgram`의 증명은 완성된 것일까? Lean에 물어보면 알 수 있다.
-/

#print axioms wholeProgram
-- ==> 'VC.VSU_main.wholeProgram' depends on axioms: [propext, sorryAx]

/-!
`sorryAx`가 나오는 까닭은 `ch14_VSU_stack`의 본문 보조정리가 연습문제이기 때문이다. 문제를 모두 풀면 사라진다.

## 건전성

`sorryAx`가 사라지면 우리는 무엇을 얻은 것일까? 서로 다른 개념을 구별해야 한다.

  - _C 프로그램_: 컴파일러가 읽는 텍스트.
  - 그 프로그램의 _의미론_: 프로그램을 실행할 때의 동작.
  - _컴포넌트_: 프로그램의 함수들이 명세를 만족한다는 증명을 모은 것.
  - _단위_: 내부 명세를 감추어 가져오는 것과 공개하는 것만 보이게 만든 컴포넌트.

원래 개발에는 이 네 가지가 모두 있다. C 프로그램을 파싱해 구문 트리를 만들고, CompCert 프로젝트가 그런 트리의 연산 의미론을
정의하며, VST의 프로그램 논리는 이 의미론에 대해 _건전하다_는 증명이 있다. 링크한 프로그램의 모든 함수가 명세를 만족함을 논리에서
증명하면, 그 프로그램은 연산 의미론에서 안전하게 실행되고 명세에 따라 외부 환경과 상호작용한다는 뜻이다.

이 판에는 마지막 두 개념에 대응하는 것만 있다. C의 구문 트리도 의미론도 없으므로 적용할 건전성 정리도 없다. `wholeProgram`은
`ch14_VSU_stack`과 `ch15_VSU_triang`에서 적은 관계를 직접 다룬다.

  - 올바른 초기 힙에서 시작해 _반환하는_ 실행은 모두 55를 반환한다고 말한다.
  - `StackModel`의 규칙과 라이브러리의 정확성을 가정한다.
  - 그런 실행이 존재한다는 것, 프로그램이 비정상 종료하지 않는다는 것, `stack2.c`, `triang2.c`, `main2.c`가 이 관계들처럼
    동작한다는 것은 말하지 않는다.

`ch19_VSU_main2`에서는 실행할 수 있는 모델을 다룬다. 그 모델에서는 실행이 존재한다는 것을 Lean이 계산으로 확인할 수 있다.

## 다음 장: `ch18_VSU_stdlib2`
-/

end VC.VSU_main
