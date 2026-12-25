import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

/-!
# malloc/free/exit 공리화

`stdlib.c`는 `malloc`, `free`, `exit`를 외부 함수로 선언한다. 코드가 없으므로 본문에 대해 증명할 것도 없다. 명세를 만족한다고
_가정_할 뿐이다. 이 장에서는 이런 가정을 어떻게 적는지, 그리고 클라이언트가 검증된 라이브러리와 구별할 수 없는 형태로 결과를
제시하려면 어떻게 하는지 살펴본다.
-/

namespace VC.VSU_stdlib

open VC.Spec_stdlib

/-!
## Lean 모델

외부 함수도 앞에서처럼 호출 전 힙, 결과, 호출 후 힙 사이의 관계로 나타낸다. 부분 정확성은 호출이 실제로 반환하는 모든 전이에 대한
성질이다.
-/

def Satisfies {H R : Type} (exec : H → R → H → Prop) (spec : Contract H R) : Prop :=
  ∀ before r after, spec.pre before → exec before r after → spec.post r after

/-!
이것은 `ch13_Spec_stdlib`의 `CorrectReturn`과 같은 개념이다.
-/

example {H R : Type} (exec : Returns H R) (spec : Contract H R) :
    Satisfies exec spec = CorrectReturn exec spec := rfl

/-!
이 모듈은 APD를 가져오지 않으므로 APD를 매개변수로 받지 않는다. 보통 이 단계에서는 술어 `memMgr`의 구현을 보여 주는
`MallocFreeAPD`를 구성한다. 여기서는 그런 값 `M`이 있다고 가정한다. `ExternalLibrary m`은 모든 가정을 모은 것이다.

  - `M`: 어떤 추상 술어들.
  - `initialize`: 메모리 관리자가 빈 힙에서 시작할 수 있다는 사실. 우리 프로그램의 관점에서 메모리 관리자가 쓰는 메모리는 없다는
    뜻이다.
  - 세 함수의 동작.
  - 각 함수에 대한 사실. 평범한 C 함수라면 본문의 정확성 증명이 이 자리에 온다.
-/

structure ExternalLibrary {H : Type} (m : Memory H) where
  M : MallocFreeAPD m
  «initialize» : Entails m.emp M.memMgr
  malloc : Int → H → Nat → H → Prop
  free : Nat → H → Unit → H → Prop
  exit : Int → H → Unit → H → Prop
  bodyMalloc : ∀ n, Satisfies (malloc n) (mallocSpec M n)
  bodyFree : ∀ n p, Satisfies (free p) (freeSpec M n p)
  bodyExit : ∀ n, Satisfies (exit n) (exitSpec m n)

/-!
`initialize`는 Lean의 키워드이므로 정의에서는 `«`와 `»` 사이에 적는다.

### 공리가 아니라 전제로 두는 가정

Lean에는 `axiom` 명령도 있으므로 `M`, `bodyMalloc` 등을 공리로 선언할 수도 있었다. 그러면 이들에 의존하는 정리가 모두 그 공리에
조용히 기대게 되고, 공리들이 서로 모순이라면 무엇이든 증명할 수 있게 된다. 여기서는 그 대신 구조체를 쓴다. 외부 라이브러리에 관한
정리에는 매개변수 `library : ExternalLibrary m`이 있어서 무엇을 어디에서 가정하는지 그대로 드러난다. 논리적인 내용은 같다. 실제
`malloc`에 관한 가정이라는 점은 바뀌지 않는다.

`exit` 명세의 사후조건은 `False`다. 따라서 적어도 사전조건이 요구하는 빈 힙에서 호출하면 `exit`는 반환하지 않는다고 결론 내릴 수
있다.
-/

theorem exitCannotReturn {H : Type} {m : Memory H} (lib : ExternalLibrary m)
    (n : Int) (h h' : H) (he : m.emp h) : ¬ lib.exit n h () h' :=
  fun step => lib.bodyExit n h () h' he step

/-!
거꾸로 절대 반환하지 않는 함수는 모든 계약을 만족한다. 부분 정확성을 택했으므로 치러야 하는 대가다.
-/

example {H R : Type} (spec : Contract H R) : CorrectReturn (fun _ _ _ => False) spec :=
  fun _ _ _ _ step => step.elim

/-!
### 내부 함수

`stdlib.c`에는 공개하지 않는 내부 함수가 하나 있으므로 여느 때처럼 그 함수의 명세도 작성해야 한다. 이 `placeholder` 함수의 유일한
목적은 원래 개발에서 사용한 C 프런트엔드가 `malloc`, `free`, `exit`의 외부 선언을 유지하게 하는 것이다. 실제로 `placeholder()`를
호출하는 곳은 없으므로 사전조건이 `False`인 자명한 명세를 줄 수 있다.
-/

def placeholderSpec {H : Type} : Contract H Int where
  pre := fun _ => False
  post := fun _ _ => True

/-!
이 함수를 호출해도 되는 힙이 없으므로 어떤 본문이든 이 명세를 만족한다.
-/

theorem placeholderCorrect {H : Type} (body : Returns H Int) : CorrectReturn body placeholderSpec :=
  fun _ _ _ h _ => False.elim h

/-!
## 단위 구성하기

이제 앞에서와 같은 방식으로 구성 요소를 조립할 수 있다. 타입 `LibraryCalls`에는 공개 함수들의 동작이 있고, `Implements`는 이를
인터페이스와 연결한다.
-/

structure LibraryCalls (H : Type) where
  malloc : Int → Returns H Nat
  free : Nat → Returns H Unit
  exit : Int → Returns H Unit

structure Implements {H : Type} (calls : LibraryCalls H) (api : MallocFreeASI H) : Prop where
  malloc : ∀ n, CorrectReturn (calls.malloc n) (api.malloc n)
  free : ∀ n p, CorrectReturn (calls.free p) (api.free n p)
  exit : ∀ n, CorrectReturn (calls.exit n) (api.exit n)

def calls {H : Type} {m : Memory H} (library : ExternalLibrary m) : LibraryCalls H :=
  ⟨library.malloc, library.free, library.exit⟩

/-!
C 수준에서 검증할 때는 외부 함수에 대한 의무가 하나 더 있다. 외부 함수가 결과 레지스터에 남기는 값이 C 원형의 반환 타입에 맞아야
한다. 이 모델에서는 증명할 것이 없다. `malloc`의 결과가 주소라는 사실이 이미 타입 `Returns H Nat`에 들어 있기 때문이다.

단위마다 비공개 전역 변수로 자신의 지역 상태를 구성할 수도 있다. 그럴 때는 변수들의 초깃값이 추상 술어를 만족함을 증명해야 한다.
`stdlib.c` 모듈에는 전역 변수가 없어서 여기서는 가정의 필드 `initialize`로 충분하다. 좀 더 흥미로운 예는 `ch18_VSU_stdlib2`의
`initializeGlobals`를 보자.

이제 구성 요소가 모두 준비되었으므로 하나로 묶을 수 있다.
-/

theorem mallocFreeVSU {H : Type} {m : Memory H} (library : ExternalLibrary m) :
    Implements (calls library) (mallocFreeASI library.M) :=
  ⟨library.bodyMalloc, library.bodyFree, library.bodyExit⟩

/-!
결론의 형태는 본문까지 검증한 라이브러리의 결론과 같다. 증명은 가정을 되풀이할 뿐이므로 `malloc`에 대해 새로 알려 주는 것은 없다.
여기서 얻는 것은 클라이언트가 기대하는 라이브러리의 형태다. 이 증명이 어떤 공리를 쓰는지 Lean에 물어볼 수 있다.
-/

#print axioms mallocFreeVSU
-- ==> 'VC.VSU_stdlib.mallocFreeVSU' does not depend on any axioms

/-!
공리는 없다. 하지만 가정은 정리의 문장, 곧 `library`의 타입에 들어 있다는 점을 기억하자. 이 타입의 값이 존재한다는 것도 보이지
않았고, 그 값이 여러분의 컴퓨터에 있는 C 라이브러리를 기술한다는 것은 더더욱 보이지 않았다.

## 다음 장: `ch17_VSU_main`
-/

end VC.VSU_stdlib
