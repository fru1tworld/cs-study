import SoftwareFoundation.«05_VC».ch17_VSU_main
import SoftwareFoundation.«05_VC».ch18_VSU_stdlib2

/-!
# stdlib 대신 stdlib2와 링크하기

이번 장에서는 stack/triang 프로그램을 `stdlib2`와 링크한다. `stdlib`가 malloc/free/exit를 외부 함수로 공리화했다면, `stdlib2`는 이들을
프로그램 내부에서 구현한다.

## C 프로그램

두 프로그램이 사용하는 `main` 함수는 완전히 같다.

```c
#include <stddef.h>
#include "stdlib.h"
#include "stack2.h"
#include "triang2.h"

int main(void) {
  return triang(10);
}
```

차이는 Makefile뿐이다. 유닉스의 `ld`나 `cc` 명령이 `stdlib.o` 대신 `stdlib2.o`를 함께 링크한다.

클라이언트는 라이브러리의 비공개 데이터 표현 등 내부 사항을 알 필요가 없으므로 증명도 거의 달라지지 않아야 한다. 실제로
`ch17_VSU_main`의 정리 `wholeProgram`을 그대로 다시 쓸 수 있다. 아울러 공개 함수의 명세를 약화해 공개 범위를 제한하는 방법을
소개한다. 함수를 비공개로 바꾸는 것보다 일반적인 방법이다. 장의 끝에서는 프로그램 전체의 실행 가능한 모델을 다룬다.

이번에도 아래의 문장들은 Lean 모델에 관한 것이며, 어느 것도 C 프로그램을 검증하지 않는다.
-/

namespace VC.VSU_main2

/-!
## 인터페이스 링크하기

`stdlib2.c`의 컴포넌트에는 외부 함수가 없다. 세 함수를 C로 구현했기 때문이다. 앞에서와 같은 `stackTriang`과 링크하면 밖에서 제공해야
할 것이 하나도 남지 않는다.
-/

open VC.VSU_main (Component link privatizeExports stackTriang)

def stdlib2Component : Component := { VC.VSU_intro.stdlib2 with externs := [] }

def core2 : Component :=
  privatizeExports (link stackTriang stdlib2Component) [.malloc, .free, .exit]

example : core2.externs = [] := by decide
example : core2.imports = [] := by decide
example : core2.exports = VC.VSU_main.core.exports := by decide

/-!
## 공개 함수를 조정하는 또 다른 방법

`ch17_VSU_main`에서는 `privatizeExports`로 `stackTriang₁`의 공개 목록을 제한해 `stackTriang`을 만들었다. 함수 명세 일부를 약화하는
방식으로도 공개 범위를 제한할 수 있다. 이렇게 하면 클라이언트에 제공하는 정보를 줄여 추상화 수준을 높일 수 있다.

어떤 단위에 명세가 딸린 공개 목록이 있고 이를 새 목록으로 바꾸고 싶다고 하자. 다음 조건을 만족하면 바꾸어도 된다.

  - 새 목록에 중복된 이름이 없고,
  - 새 목록의 모든 이름과 그 명세에 대해, 원래 목록에도 같은 이름이 있고 거기 딸린 명세가 새 명세를 정제하면 된다(`ch13_Spec_stdlib`의
    `Refines`).

정확성에 중요한 것은 두 번째 조건이다. 함수 하나에 대해 쓰면 다음과 같다.
-/

open VC.Spec_stdlib VC.VSU_stdlib

theorem restrictExport {H R : Type} (exec : H → R → H → Prop)
    (provided requested : Contract H R) (implementation : Satisfies exec provided)
    (weaker : Refines provided requested) : Satisfies exec requested := by
  intro before r after hpre step
  exact weaker.2 r after (implementation before r after (weaker.1 before hpre) step)

/-!
남는 명세를 바꾸지 않고 다른 함수만 비공개로 바꾸는 것은 특수한 경우다. 그때 필요한 정제는 반사성이다. 정제는 합성할 수도 있으므로
공개 범위를 단계적으로 제한할 수 있다.
-/

theorem refinesRefl {H R : Type} (c : Contract H R) : Refines c c :=
  ⟨fun _ h => h, fun _ _ h => h⟩

theorem refinesTrans {H R : Type} {a b c : Contract H R} (ab : Refines a b) (bc : Refines b c) :
    Refines a c :=
  ⟨fun h pre => ab.1 h (bc.1 h pre), fun r h post => bc.2 r h (ab.2 r h post)⟩

/-!
stack+triang+main 프로그램에 꼭 필요한 작업은 아니지만 그 과정을 살펴보자. 클라이언트에게 `triang`이 어떤 수를 반환하는지는 숨기고
음수가 아니라는 사실만 알리고 싶다고 하자. 다음 계약이 그 내용이고, 정제도 쉽게 증명할 수 있다.
-/

def vagueSpec {H : Type} {m : Memory H} (M : MallocFreeAPD m) : Contract H Int where
  pre := M.memMgr
  post := fun r h => 0 ≤ r ∧ sep m (fun _ => True) M.memMgr h

theorem descendingSumNonneg (n : Nat) : 0 ≤ (VC.VSU_triang.descending n).sum := by
  induction n with
  | zero => simp [VC.VSU_triang.descending]
  | succ n ih =>
    simp only [VC.VSU_triang.descending, List.sum_cons]
    exact Int.add_nonneg (Int.natCast_nonneg _) ih

theorem vagueRefinement {H : Type} {m : Memory H} (M : MallocFreeAPD m) (n : Nat) :
    Refines (VC.VSU_triang.leakySpec M n) (vagueSpec M) :=
  ⟨fun _ h => h, fun _ _ h => ⟨h.1 ▸ descendingSumNonneg n, h.2⟩⟩

example {H : Type} {m : Memory H} (M : MallocFreeAPD m) (S : VC.Spec_stack.StackAPD m)
    (ops : VC.VSU_stack.StackCalls H)
    (api : VC.VSU_stack.Implements ops (VC.Spec_stack.stackASI M S)) (n : Nat) :
    Satisfies (VC.VSU_triang.triangRun ops n) (vagueSpec M) :=
  restrictExport _ _ _ (VC.VSU_triang.triangLeaky M S ops api n) (vagueRefinement M n)

/-!
정제로 단위를 조정하고 추상화하는 더 본격적인 예는 Lennart Beringer의 ESOP'21 논문 “Verified Software Units”를 참고하자.

## 풀 할당기를 쓴 전체 프로그램

이제 `ch18_VSU_stdlib2`의 술어를 사용한다. 클라이언트 증명은 C 모듈 내부의 전역 변수 초기화 상태에서 시작하고, `initializeGlobals`가
이를 `memMgr`로 바꾼다. 첫 번째 정리는 `externalMainReturns`에 대응하며 빈 스택에 관한 같은 전제가 있다.
-/

theorem poolMainReturns {H : Type} {m : Memory H} (fields : VC.VSU_stdlib2.PoolLayout H)
    (laws : VC.VSU_stdlib2.PoolLayoutLaws m fields) (S : VC.Spec_stack.StackAPD m)
    (ops : VC.VSU_stack.StackCalls H)
    (api : VC.VSU_stack.Implements ops (VC.Spec_stack.stackASI (VC.VSU_stdlib2.mallocFreeAPD fields laws) S))
    (empty : VC.VSU_triang.EmptyStackDisposable S)
    (empLeft : ∀ a b h, m.split a b h → m.emp a → b = h)
    {h h' : H} {r : Int} (initial : VC.VSU_stdlib2.globalInitializer (m := m) fields h)
    (steps : VC.VSU_main.linkedMain ops h r h') : r = 55 :=
  VC.VSU_main.linkedMainCorrect (VC.VSU_stdlib2.mallocFreeAPD fields laws) S ops api empty empLeft
    h r h' (VC.VSU_stdlib2.initializeGlobals fields h initial) steps

/-!
이 전제가 없는 `wholeProgram`을 쓰려면 풀 할당기를 `LinkedLibrary`로 묶어야 한다. 각 필드를 `linkExternal`의 것과 비교해 보자. 이제
추상 술어는 구체적인 정의이고, 초기 힙에는 전역 변수가 들어 있다. 함수 본문의 정확성은 여전히 전제 `correct`다.
-/

def linkPool {H : Type} {m : Memory H} (fields : VC.VSU_stdlib2.PoolLayout H)
    (laws : VC.VSU_stdlib2.PoolLayoutLaws m fields) (imports : VC.VSU_stack.StackImports H)
    (correct : VC.VSU_stack.ImportsCorrect m imports
      (mallocFreeASI (VC.VSU_stdlib2.mallocFreeAPD fields laws))) :
    VC.VSU_main.LinkedLibrary m where
  M := VC.VSU_stdlib2.mallocFreeAPD fields laws
  initial := VC.VSU_stdlib2.globalInitializer (m := m) fields
  «initialize» := VC.VSU_stdlib2.initializeGlobals fields
  imports := imports
  correct := correct

/-!
이 모든 작업의 요점이 여기에 있다. 라이브러리의 한 구현을 다른 구현으로 바꾸었지만 stack, triang, main에 관한 증명은 조금도 고치지
않고 다시 사용한다. `ch17_VSU_main`의 예와 다른 것은 `wholeProgram`의 첫 번째 인수뿐이다.
-/

theorem poolProgram {H : Type} {m : Memory H} (fields : VC.VSU_stdlib2.PoolLayout H)
    (laws : VC.VSU_stdlib2.PoolLayoutLaws m fields) (imports : VC.VSU_stack.StackImports H)
    (correct : VC.VSU_stack.ImportsCorrect m imports
      (mallocFreeASI (VC.VSU_stdlib2.mallocFreeAPD fields laws)))
    {f : VC.VSU_stack.Fields H} {acc : VC.VSU_stack.FieldAccess H}
    (model : VC.VSU_stack.StackModel m f acc) :
    CorrectReturn (VC.VSU_main.linkedMain (VC.VSU_stack.stackCalls imports f acc))
      ⟨VC.VSU_stdlib2.globalInitializer (m := m) fields, fun r _ => r = 55⟩ :=
  VC.VSU_main.wholeProgram (linkPool fields laws imports correct) model

/-!
물론 두 프로그램이 모든 면에서 같은 것은 아니다. `stdlib2.c`와 링크한 프로그램은 셀을 80000개보다 많이 쓸 수 없고, `exit`를 호출하면
무한히 반복한다. 라이브러리의 명세는 둘 다 허용한다. 따라서 명세만으로 올바르다고 증명한 클라이언트는 여전히 올바르다.

## 실행 가능한 모델: 셀의 리스트

위의 정리들은 반환하는 실행에 관한 것이고 C 메모리에 대한 가정에 의존한다. 이를 보완하기 위해 Lean이 _실행할_ 수 있는 모델을
살펴보자. 첫 번째 모델은 `ch18_VSU_stdlib2`의 할당기 `Pool`과 리스트로 나타낸 스택을 결합한다. 스택이 소유한 각 셀에는 풀 안에서의
인덱스와 그곳에 저장된 수가 들어 있다.
-/

abbrev OwnedStack := List (Nat × Nat)

def pushIncreasing (wordBytes : Nat) : Nat → VC.VSU_stdlib2.Pool →
    Option (OwnedStack × VC.VSU_stdlib2.Pool)
  | 0, pool => some ([], pool)
  | n + 1, pool => do
    let (cells, pool) ← pushIncreasing wordBytes n pool
    let (p, pool) := VC.VSU_stdlib2.malloc wordBytes (2 * wordBytes) pool
    let idx ← p
    pure ((idx, n + 1) :: cells, pool)

def popAndAdd (cells : OwnedStack) (pool : VC.VSU_stdlib2.Pool) :
    Nat × VC.VSU_stdlib2.Pool :=
  match cells with
  | [] => (0, pool)
  | (idx, x) :: rest =>
    let (total, pool) := popAndAdd rest (VC.VSU_stdlib2.free (some idx) pool)
    (x + total, pool)

/-!
결과가 `none`이면 할당에 실패해 프로그램이 `exit`를 호출했다는 뜻이다. `triang2.c`에서처럼 `triang`이 반환한 뒤에도 헤더는 할당된
상태로 남는다.
-/

def main (wordBytes : Nat) : Option (Nat × VC.VSU_stdlib2.Pool) := do
  let (header, pool) := VC.VSU_stdlib2.malloc wordBytes wordBytes VC.VSU_stdlib2.initial
  let _ ← header
  let (stack, pool) ← pushIncreasing wordBytes 10 pool
  pure (popAndAdd stack pool)

#eval main 8
-- ==> some (55, { next := 11, freeCells := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] })

/-!
### 연습문제 (body_main)

`ch18_VSU_stdlib2`에서 언급한 두 포인터 크기에 대해 `main`이 55를 반환함을 증명하자. 각 경우에 인수가 고정되어 있으므로 프로그램을
그대로 실행하면 된다.
-/

theorem bodyMain (wordBytes : Nat) (abi : wordBytes = 4 ∨ wordBytes = 8) :
    (main wordBytes).map Prod.fst = some 55 := by
  sorry

/-!
## 실행 가능한 모델: 연결된 셀

두 번째 실행 가능한 모델은 C 코드에 더 가깝다. 스택은 리스트가 아니라 서로를 가리키는 헤더와 노드이고, 이들은 풀 인덱스를 셀에
대응시키는 메모리에 저장된다.
-/

namespace PoolProgram

/-!
주소는 C의 풀 안에서의 인덱스다. 헤더나 `next` 필드의 포인터를 선택적 값으로 표현해 인덱스 0인 첫 번째 셀과 C의 널 포인터를
구별한다.
-/

inductive Cell where
  | header (top : Option Nat)
  | node (value : Int) (next : Option Nat)
  deriving DecidableEq, Repr

structure State where
  pool : VC.VSU_stdlib2.Pool
  cells : Nat → Option Cell

def initial : State := ⟨VC.VSU_stdlib2.initial, fun _ => none⟩

/-!
이 모델에서는 잘못된 실행이 드러난다. `Stop`은 중간에 멈추는 경우를 나열한다. `exit` 호출, 할당되지 않았거나 타입이 맞지 않는 셀에
대한 접근, 부호 있는 정수의 오버플로다. 멈출 수 있는 함수는 `Except Stop _` 타입의 값을 반환한다.
-/

inductive Stop where
  | exit (code : Int)
  | invalidAccess
  | signedOverflow
  deriving DecidableEq, Repr

def store (s : State) (p : Nat) (c : Option Cell) : State :=
  { s with cells := fun q => if q = p then c else s.cells q }

/-!
`allocate`는 `surely_malloc`을 호출한 뒤 새 셀을 초기화하는 역할을 한다.
-/

def allocate (wordBytes words : Nat) (s : State) (c : Cell) : Except Stop (Nat × State) :=
  let (addr, pool) := VC.VSU_stdlib2.malloc wordBytes (words * wordBytes) s.pool
  match addr with
  | none => .error (.exit 1)
  | some p => .ok (p, store { s with pool := pool } p (some c))

/-!
`push`와 `pop`은 헤더를 읽어 맨 위 셀을 찾고 `stack2.c`에서처럼 연결을 바꾼다. `pop`이 끝나면 그 셀은 메모리에서 사라지므로, 나중에
다시 접근하면 `invalidAccess`로 멈춘다.
-/

def push (wordBytes p : Nat) (value : Int) (s : State) : Except Stop State := do
  let some (.header prev) := s.cells p | throw .invalidAccess
  let (node, s) ← allocate wordBytes 2 s (.node value prev)
  return store s p (some (.header (some node)))

def pop (p : Nat) (s : State) : Except Stop (Int × State) := do
  let some (.header (some q)) := s.cells p | throw .invalidAccess
  let some (.node x next) := s.cells q | throw .invalidAccess
  let s := store s p (some (.header next))
  let s := store s q none
  return (x, { s with pool := VC.VSU_stdlib2.free (some q) s.pool })

/-!
두 루프는 C 코드에서 덧셈을 하는 자리에서 오버플로를 검사한다.
-/

def pushIncreasing (wordBytes p : Nat) : Nat → State → Except Stop State
  | 0, s => .ok s
  | n + 1, s => do
    let s ← pushIncreasing wordBytes p n s
    if Int.ofNat (n + 1) ≥ 2^31 then throw .signedOverflow
    push wordBytes p (Int.ofNat (n + 1)) s

def popAndAdd (p : Nat) : Nat → Int → State → Except Stop (Int × State)
  | 0, acc, s => .ok (acc, s)
  | n + 1, acc, s => do
    let (x, s) ← pop p s
    let next := acc + x
    if next < -(2^31 : Int) ∨ 2^31 ≤ next then throw .signedOverflow
    popAndAdd p n next s

def main (wordBytes : Nat) : Except Stop (Int × State) := do
  let (p, s) ← allocate wordBytes 1 initial (.header none)
  let s ← pushIncreasing wordBytes p 10 s
  popAndAdd p 10 0 s

/-!
`State`에는 함수가 들어 있어 출력하거나 비교할 수 없다. `observe`는 `main`이 반환한 뒤 살펴볼 수 있는 부분을 돌려준다. 반환값, 할당기의
전역 변수, 인덱스 0의 셀이다.
-/

def observe (wordBytes : Nat) : Except Stop (Int × Nat × List Nat × Option Cell) := do
  let (r, s) ← main wordBytes
  return (r, s.pool.next, s.pool.freeCells, s.cells 0)

/-!
두 워드 크기에서 모두 정상적으로 반환한다. `exit` 호출도, 잘못된 접근도, 오버플로도 없다. 노드 열 개는 모두 해제되고 헤더는 할당된
상태로 남는다. `ch15_VSU_triang`에서 논의한 누수가 이것이다.
-/

set_option maxRecDepth 8192 in
theorem mainReturns (wordBytes : Nat) (abi : wordBytes = 4 ∨ wordBytes = 8) :
    observe wordBytes = .ok (55, 11, [1,2,3,4,5,6,7,8,9,10], some (.header none)) := by
  rcases abi with rfl | rfl <;> rfl

/-!
빈 스택에 `pop`을 호출하면 어떻게 되는지도 확인할 수 있다.
-/

example : (do let (p, s) ← allocate 8 1 initial (.header none); popAndAdd p 1 0 s).map Prod.fst
    = .error .invalidAccess := rfl

end PoolProgram

/-!
## 무엇을 확인했는가

`mainReturns`는 실행 가능한 모델 하나의 실행 하나에 관한 문장이고, 실제로 실행해서 증명한다. `poolProgram`은 가정을 만족하는 모든 힙
모델에서 반환하는 모든 실행에 관한 문장이고, `ch14_VSU_stack`의 연습문제를 풀었다면 모듈의 인터페이스로부터 증명된다. 두 모델이 서로
일치한다는 것은 증명하지 않았고, 어느 쪽도 C 소스에서 이끌어 낸 것이 아니다. 이 간격을 메우는 것이 바로 C의 형식 의미론과, 그
의미론에 대해 건전한 프로그램 논리가 하는 일이다.
-/

end VC.VSU_main2
