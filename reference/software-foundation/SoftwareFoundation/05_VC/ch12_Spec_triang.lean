import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

/-!
# Triang 모듈의 명세

이제 `triang2` 모듈의 추상 명세 인터페이스(ASI)를 작성한다.

## C 프로그램

### triang2.h

```c
#include <stddef.h>
int triang (int n);
```

이 헤더를 보면 triang 모듈이 함수 하나만 공개한다는 것을 알 수 있다. 이 함수는 입력 n의 삼각수, 즉 1+2+...+n을 계산한다.

### triang2.c

```c
#include <stddef.h>
#include "stdlib.h"
#include "stack2.h"
#include "triang2.h"

void push_increasing (struct stack *st, int n) {
  int i=0;
  while (i<n) { i++; push(st,i); }
}

int pop_and_add (struct stack *st, int n) {
  int i=0;
  int t, s=0;
  while (i<n) { t=pop(st); s += t; i++; }
  return s;
}

int triang(int n) {
  struct stack *st;
  int i,t,s;
  st = newstack();
  push_increasing(st, n);
  s = pop_and_add(st, n);
  return s;
}
```

`triang2.c`의 `push_increasing`과 `pop_and_add`는 `ch04_Verif_triang`에서 본 함수와 같다. 두 함수는 모듈 내부에서만 사용하고 외부에는
공개하지 않는다. 일반적인 C 프로그램에서는 가시성을 제한하려고 이 함수들을 `static`으로 선언할 수 있지만, 여기서는 다음 두 가지
이유로 그렇게 하지 않는다.

  - 증명에서는 모듈의 명세로 함수 사용 범위를 제한한다. 인터페이스에 두 함수를 적지 않으면 된다.
  - triang 모듈을 여러 `.c` 파일에 나누어 구현하면 모듈 내부 함수를 파일 사이에서 참조해야 할 수도 있다. C의 `static`은 이 경우에
    맞지 않지만, 모듈 명세로는 여전히 이런 구조를 기술할 수 있다.
-/

namespace VC.Spec_triang

open VC.Spec_stdlib

/-!
## 추상 술어 선언(APD)

이 모듈의 외부 인터페이스에는 추상 자료형이 없다. `int triang (int n)`이 사용하는 타입은 `int`뿐이다. 따라서 이 모듈 자체를 위해
APD를 선언할 필요는 없다.

반대로 API에서 여러 추상 자료형을 사용하면 APD도 여러 개일 수 있다. APD와 ASI가 일대일로 대응하는 것은 아니다.

## 추상 명세 인터페이스(ASI)

`triang` 함수는 사전조건과 사후조건에서 메모리 관리자의 술어 `memMgr`를 사용하므로 `MallocFreeAPD`를 명시해야 한다. 그래서 명세는
매개변수 `M : MallocFreeAPD m`을 받는다.

이 모듈의 구현은 `StackAPD`를 사용하지만, 그 사용은 모듈 내부에 한정된다. 따라서 외부 인터페이스 명세에는 적을 필요가 없다. 실제로
이 파일은 `ch11_Spec_stack`을 가져오지 않는다.

### 명세

#### 연습문제: 별 2개, 표준 (triang_spec)

`sorry`를 지우고 `triang` 함수의 동작을 올바르게 기술하는 계약을 작성해 보자. 매개변수 `n`은 호출할 때 넘기는 인수이고, 결과 타입
`Int`는 반환하는 수다. 사전조건과 사후조건에는 모두 `M.memMgr`가 있어야 한다. 삼각수 계산에서 오버플로가 발생하지 않도록
사전조건에서 입력의 상한을 표현 가능한 최댓값의 제곱근 정도로 제한하는 방법이 있다.
-/

def triangSpec {H : Type} {m : Memory H} (M : MallocFreeAPD m) (n : Int) :
    Contract H Int := by
  sorry

/-!
명세에 문제가 있으면 `ch15_VSU_triang`의 `bodyTriang`을 증명할 때 드러난다. `triang`의 모델이 `triangSpec`을 만족한다는 정리다.
그때 이곳으로 돌아와 명세를 조정하면 된다. 명세가 너무 약할 수도 있다. 그러면 증명은 되지만 결과를 알아야 하는 클라이언트가 더
나아가지 못한다.

`push_increasing`과 `pop_and_add`는 `triang` 내부에서만 사용하고 모듈 밖으로 공개하지 않는다. 따라서 두 함수의 명세는 여기 적을
필요가 없다.

#### Triang ASI 완성하기

이제 Triang의 추상 명세 인터페이스는 외부에 공개하는 함수 명세를 모은 것이다. 여기에는 명세가 하나뿐이다.
-/

structure TriangASI (H : Type) where
  triang : Int → Contract H Int

def triangASI {H : Type} {m : Memory H} (M : MallocFreeAPD m) : TriangASI H :=
  ⟨triangSpec M⟩

/-!
`triangASI`의 매개변수는 메모리 관리자뿐이다. 타입 어디에도 `StackAPD`가 나오지 않는다.
-/

#check @triangASI
-- ==> @triangASI : {H : Type} → {m : Memory H} → MallocFreeAPD m → TriangASI H

/-!
## 다음 장: `ch13_Spec_stdlib`
-/

end VC.Spec_triang
