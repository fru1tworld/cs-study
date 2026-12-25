/-!
# 검증된 소프트웨어 단위(Verified Software Units) 소개

## 돌아보기: 모듈 하나로 된 프로그램

지금까지 C의 자료구조(배열, 포인터, 구조체, 정수), 제어 구조(함수, 조건문, 반복문), 추상화 수단(데이터 추상화, 모듈
인터페이스)을 사용하는 프로그램을 추론하는 방법을 살펴봤다. 마지막 해시 테이블 연습문제에서는 이 기법들을 함께 사용하면서
함수형 모델로 증명을 나누는 방법도 다뤘다. 함수형 모델 자체의 성질은 `ch08_Hashfun`에서 증명하고, 구현이 그 모델을 정제한다는
증명은 `ch09_Verif_hash`에서 별도로 다뤘다.

## 다음 주제: 모듈 단위로 프로그램 검증하기

Verified Software Toolchain(VST)에는 모듈형 C 프로그램을 검증하는 기능이 있다. 이름은 Verified Software Units(VSU)이며 Lennart
Beringer가 설계하고 구현했다. VST와 VSU 모두 Lean에는 없다. 이어지는 장들에서는 그 개념을 유지하되, C 모듈의 _모델_ 위에서 Lean
구조체로 표현한다. 이 장들의 어떤 정리도 C 프로그램을 검증하지 않는다.

C 프로그램의 모듈에는 다음과 같은 특징이 있다.

  - 하나 이상의 `.c` 파일에 걸쳐 구현한다.
  - `.h` 파일에 선언한 함수들을 API로 공개한다.
  - 모듈 밖에 공개하지 않는 함수가 있을 수 있다.
  - 다른 모듈의 `.h` 파일에 선언된 함수들을 가져와 사용한다.
  - 클라이언트 모듈에 내부 표현을 공개하지 않아야 하는 자료구조를 다룰 수 있다.
  - 자체 전역 변수를 둘 수 있으며, 다른 모듈에서 그 변수를 직접 조작하지 못하게 해야 할 수도 있다.

C에는 하나의 `.c` 파일 안에서만 전역으로 쓰이고 다른 파일에 공개되지 않는 `static` 함수와 변수가 있다. 여기서는 이 기능에
의존하지 않는다.

  - 하나의 모듈을 여러 `.c` 파일로 구현할 수 있는데, `static`은 그런 범위까지 일반화되지 않는다.
  - 모듈의 명세로도 이런 사용 범위를 제한할 수 있다. 인터페이스에 적지 않은 것은 클라이언트의 증명에서 쓸 수 없다.

따라서 모듈의 비공개 함수와 변수도 C의 관점에서는 `extern`이다.

앞 장에서 본 C 프로그램 stack, strlib, hash는 이미 이런 의미의 모듈로 작성되어 있다. 다만 `ch03_Verif_stack`과
`ch09_Verif_hash`에서는 데이터 추상화를 강제하거나 모듈을 서로 합치는 방법까지 다루지 않았다. 다음 장들에서는 이 관점에서 스택
프로그램을 다시 살펴본다.

모듈 하나(예를 들어 Stack)를 검증할 때는 보통 다음 부분으로 나누어 작업한다.

  - _함수형 모델_. 해시 테이블에서 `ch08_Hashfun`이 맡은 역할과 같다. 스택의 함수형 모델은 정수 리스트만으로 충분하므로
    `ch11_Spec_stack`에 함께 둔다.
  - 모듈의 _API 명세_인 `ch11_Spec_stack`. 클라이언트가 가져다 쓰는 파일이다. 함수 명세와 추상 자료형(ADT)의 이름 등이 들어간다.
    함수 본문의 구현, ADT의 내부 표현, API로 공개할 의도가 없는 내부 함수는 이 파일에 드러내지 않는 것이 중요하다.
  - _구현 증명_인 `ch14_VSU_stack`. `stack2.c`에 있는 함수 본문의 모델이 `ch11_Spec_stack`의 API 명세를 만족함을 보인다.

## C 프로그램

모듈 단위 검증을 연습하기 위해 `ch03_Verif_stack`과 `ch04_Verif_triang`에서 소개한 `stack.c`를 사용한다. 먼저 프로그램을 다음과
같이 모듈로 나누자.

### stdlib.h

```c
#include <stddef.h>
extern void * malloc (size_t n);
extern void free (void *p);
extern void exit(int n);
```

### stack2.h

```c
struct stack;
struct stack *newstack(void);
void push (struct stack *p, int i);
int pop (struct stack *p);
```

### triang2.h

```c
int triang (int n);
```

### main2.c

```c
#include "triang2.h"
int main(void) { return triang(10); }
```

물론 `stack2.h`와 `triang2.h`에 대응하는 모듈 구현인 `stack2.c`와 `triang2.c`도 있다.
-/

namespace VC.VSU_intro

/-!
## Lean 모델

먼저 모듈에서 링커가 보는 부분, 즉 이름과 타입부터 다룬다. `Function`은 예제에 나오는 C 함수를 모두 나열한다. 클라이언트용 헤더에
선언하지 않는 함수도 들어 있다. `stack2.c`의 `surely_malloc`, `stdlib.c`의 `placeholder`(`ch16_VSU_stdlib`에서 설명한다),
`triang2.c`의 두 루프 함수가 그렇다.
-/

inductive Function where
  | malloc | free | exit | placeholder | surelyMalloc | newstack | push | pop
  | pushIncreasing | popAndAdd | triang | main
  deriving DecidableEq, Repr

/-!
`CType`에는 이 함수 원형들에 나오는 타입만 둔다. `struct stack *`에 해당하는 포인터 타입 `stackPtr`은 있지만 `struct stack`에 어떤
필드가 있는지는 어디에도 적지 않는다. 헤더 `stack2.h`도 마찬가지다.
-/

inductive CType where
  | void | cint | sizeT | voidPtr | stackPtr
  deriving DecidableEq, Repr

def signature : Function → List CType × CType
  | .malloc | .surelyMalloc => ([.sizeT], .voidPtr)
  | .free => ([.voidPtr], .void)
  | .exit => ([.cint], .void)
  | .placeholder => ([], .cint)
  | .newstack => ([], .stackPtr)
  | .push | .pushIncreasing => ([.stackPtr, .cint], .void)
  | .pop => ([.stackPtr], .cint)
  | .popAndAdd => ([.stackPtr, .cint], .cint)
  | .triang => ([.cint], .cint)
  | .main => ([], .cint)

/-!
`Module`은 모듈이 가져오는 함수, 공개하는 함수, 비공개로 두는 함수를 기록한다.
-/

structure Module where
  imports : List Function
  exports : List Function
  privateFunctions : List Function

/-!
`stdlib.h`의 구현은 둘이다. `stdlib.c`는 `ch16_VSU_stdlib`부터, `stdlib2.c`는 `ch18_VSU_stdlib2`부터 사용한다. 두 구현은 같은 헤더를
공개한다.
-/

def stdlib : Module := ⟨[], [.malloc, .free, .exit], [.placeholder]⟩
def stdlib2 : Module := ⟨[], [.malloc, .free, .exit], []⟩
def stack : Module := ⟨stdlib.exports, [.newstack, .push, .pop], [.surelyMalloc]⟩
def triang : Module := ⟨stack.exports, [.triang], [.pushIncreasing, .popAndAdd]⟩
def mainModule : Module := ⟨triang.exports, [.main], []⟩

/-!
이 표들은 크기가 작아서 간단한 사실은 Lean이 계산으로 확인할 수 있다. `stdlib.h`를 보고 작성한 클라이언트는 공개 함수만으로 두
구현을 구별할 수 없다.
-/

example : stdlib.exports = stdlib2.exports := rfl

/-!
`stack2.c`가 가져오는 함수는 모두 라이브러리가 공개한다. 또 모듈의 비공개 함수는 그 모듈의 공개 함수에 들어 있지 않다.
-/

example : ∀ f ∈ stack.imports, f ∈ stdlib2.exports := by decide
example : ∀ f ∈ stack.privateFunctions, f ∉ stack.exports := by decide
example : ∀ f ∈ triang.privateFunctions, f ∉ triang.exports := by decide

/-!
`main2.c`에는 `triang`만 있으면 된다. 스택이 있다는 사실조차 알 필요가 없다.
-/

example : mainModule.imports = [.triang] := rfl

/-!
## 이름 목록에 빠져 있는 것

링커는 이름을 확인한다. C에서는 타입조차 확인하지 않으며, 그래서 양쪽에서 같은 헤더 파일을 포함한다. _검증된_ 소프트웨어 단위에서는
각 이름 옆에 명세를 둔다.

  - 가져오는 함수마다 모듈이 _가정하는_ 명세가 있다.
  - 공개하는 함수마다 그 가정 아래에서 모듈이 _보장하는_ 명세가 있다.
  - 비공개 함수에도 명세가 있지만 밖에서는 보이지 않는다.

두 모듈을 링크하면 한쪽이 보장하는 명세가 다른 쪽의 가정을 충족한다. 다음 장들에서 명세는 Lean 값이 된다. ‘가정한다’는 정리의
전제로, ‘보장한다’는 결론으로 나타내고, 링크는 한 정리를 다른 정리에 적용하는 일이 된다. 이름 목록은 `ch17_VSU_main`에서 다시
다룬다.

## 다음 장: `ch11_Spec_stack`

준비가 끝났으니 다음 장인 `ch11_Spec_stack`으로 넘어가자.
-/

end VC.VSU_intro
