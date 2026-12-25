import SoftwareFoundation.«05_VC».ch13_Spec_stdlib

/-!
# 스택 모듈의 명세

`ch03_Verif_stack`에서 살펴본 스택 모듈을 떠올려 보자. `stack.c` 한 파일에는 사실 두 모듈, stack과 triang이 들어 있었다. 이제 이
프로그램을 다음 네 부분으로 나눈다.

  - `stdlib.c`와 `stdlib.h`는 외부 라이브러리 함수 `malloc`, `free`, `exit`를 기술한다.
  - `stack2.c`와 `stack2.h`에는 `newstack`, `push`, `pop`이 들어간다.
  - `triang2.c`와 `triang2.h`에는 `push_increasing`, `pop_and_add`, `triang`이 들어간다.
  - `main2.c`에는 `triang`을 호출하는 `main` 함수가 들어간다.

## C 프로그램

스택 모듈의 헤더 파일 `stack2.h`는 다음과 같다.

```c
/* stack2.h */
#include <stddef.h>
struct stack;
struct stack *newstack(void);
void push (struct stack *p, int i);
int pop (struct stack *p);
```

이 장에서는 이 헤더의 명세를 작성한다. C 함수 본문이나 그 모델은 나오지 않는다. 명세에는 이 파일이 가져오는 `ch13_Spec_stdlib`의
정의 `Memory`, `Assertion`, `sep`, `Contract`, `MallocFreeAPD`를 사용한다. 정확한 뜻이 궁금하면 그 장의 앞부분을 먼저 읽어도 좋다.
처음 읽을 때는 다음 정도만 알아도 된다. `Assertion H`는 힙 `H`의 성질이고, `sep m P Q`는 힙을 `P`를 만족하는 부분과 `Q`를 만족하는
부분으로 나눌 수 있다는 뜻이며, `Contract`는 사전조건 `pre`와 사후조건 `post`의 쌍이다.
-/

namespace VC.Spec_stack

open VC.Spec_stdlib

/-!
## 추상 술어 선언(APD)

`ch03_Verif_stack`에서 보았듯이 스택 모듈은 추상 자료형을 구현한다. 내부 표현을 감추고 연산만 공개하는 자료구조다. C 프로그램에서 이
타입의 이름은 `struct stack`이다. 위 헤더에서는 내부 표현이 비공개라는 점을 드러내려고 필드까지 적은 `struct stack {...fields...};`
대신 `struct stack;`만 선언했다.

따라서 `stack2.h`만 포함하는 `.c` 파일에서는 각 필드에 접근할 수 없다. `struct stack *` 타입의 값을 만들고 다룰 때는 API 함수
`newstack`, `push`, `pop`을 사용하도록 설계한 것이다. 다만 C에서는 클라이언트가 `struct stack {...fields...}`를 직접 선언하거나
`struct stack *` 값을 다른 타입으로 캐스팅해 이 제약을 우회할 수 있다. 증명에서는 추상 술어 선언(Abstract Predicate Declaration,
APD)을 만들어 이 데이터 추상화를 강제할 수 있다. Lean에서는 구조체로 표현한다.
-/

structure StackAPD {H : Type} (m : Memory H) where
  stackrep : List Int → Nat → Assertion H
  localFacts : ∀ xs p h, stackrep xs p h → p ≠ 0
  validPointer : ∀ xs p, Entails (stackrep xs p) (m.validPointer p)

/-!
여기서 `stackrep`은 `ch03_Verif_stack`의 스택 술어처럼 스택의 표현 술어다. `stackrep il p`는 “주소 `p`에 수열 `il`을 표현하는
자료구조가 있다”는 단언이다. 이 선언에서는 구체적인 표현 방법을 정하지 않고 타입 `List Int → Nat → Assertion H`만 제시한다.

이 술어를 제공하는 쪽에서는 두 가지 사실도 함께 증명해야 한다. `localFacts`는 스택의 주소가 널이 아니라는 것이다. 주소 `0`이
`NULL`을 나타낸다. `validPointer`는 그 주소가 유효한 포인터라는 것으로, C에서 포인터를 다른 포인터와 비교할 때 필요한 조건이다.
클라이언트에게 이 둘은 정리가 아니라 가정이다. 구조체의 필드이므로 타입만 있고 증명은 없다. 이들을 하나의 구조체로 묶은 것이 추상
술어 선언이다. 클라이언트는 자료구조의 실제 표현, 곧 `stackrep`의 정의를 몰라도 된다.

`stackrep`의 타입을 살펴보면,
-/

#check @StackAPD.stackrep
-- ==> @StackAPD.stackrep : {H : Type} → {m : Memory H} → StackAPD m → List Int → Nat → Assertion H

/-!
값 `S : StackAPD m`이 주어졌을 때 `S.stackrep`이 `List Int → Nat → Assertion H` 타입의 관계임을 알 수 있다. 아직 그런 값은 없다. 추상
자료형의 표현은 모듈을 구현할 때 제공하고, 이 파일에서는 인터페이스만 기술하기 때문이다.

구조체에 담긴 사실은 표현이 무엇이든 모든 `S`에 대해 쓸 수 있다. 예를 들어 널 주소에는 스택이 있을 수 없다.
-/

example {H : Type} {m : Memory H} (S : StackAPD m) (xs : List Int) (h : H) :
    ¬ S.stackrep xs 0 h :=
  fun rep => S.localFacts xs 0 h rep rfl

/-!
반면 `S`만으로는 `S.stackrep [] p`가 한 워드를 소유하는지 두 워드를 소유하는지, 스택이 연결 리스트인지 증명할 방법이 없다. 그런
사실이 필요한 증명이라면 인터페이스에 관한 증명이 아니다.
-/

/-!
## 추상 명세 인터페이스(ASI)

두 모듈 사이의 명세 인터페이스는 주로 클라이언트 모듈에서 호출할 수 있는 API 함수의 명세로 이루어진다. 추상 명세
인터페이스(Abstract Specification Interface, ASI)에는 함수 명세를 제시하고 증명은 구현 쪽에 둔다. 명세의 사전조건과 사후조건에는 이
모듈이나 다른 모듈의 APD가 제공하는 분리 논리 술어를 쓸 수 있다. 이때 APD는 인터페이스의 매개변수가 된다.

스택 ASI는 두 APD를 참조한다. 하나는 메모리 관리자 모듈에서 가져오는 `MallocFreeAPD`이고, 다른 하나는 이 모듈이 내보낼
`StackAPD`다. 따라서 모든 함수 명세가 `MallocFreeAPD m` 타입의 `M`과 `StackAPD m` 타입의 `S`를 매개변수로 받는다.
-/

variable {H : Type} {m : Memory H}

/-!
### 명세

세 함수의 명세는 다음과 같다. 사전조건과 사후조건이 함께 쓰는 변수, 즉 `ch01_Verif_sumarray`의 _WITH_ 절에 해당하는 변수는 Lean
정의의 평범한 매개변수다. `M.memMgr`는 메모리 관리자의 상태를 나타낸다. 세 함수가 모두 `malloc`이나 `free`를 호출하므로 사전조건에
나오고, 호출이 끝난 뒤에도 메모리 관리자가 남아 있으므로 사후조건에도 나온다.
-/

def newstackSpec (M : MallocFreeAPD m) (S : StackAPD m) : Contract H Nat where
  pre := M.memMgr
  post := fun p => sep m (S.stackrep [] p) M.memMgr

/-!
`newstack`은 빈 스택을 가리키는 포인터 `p`를 반환한다. 아래 `pushSpec`의 사전조건에는 `i`를 부호 있는 32비트 정수로 표현할 수 있다는
조건도 있다. C 함수가 `int`를 받는 자리에 모델에서는 수학적 정수를 넘기기 때문이다.
-/

def pushSpec (M : MallocFreeAPD m) (S : StackAPD m) (p : Nat) (i : Int)
    (xs : List Int) : Contract H Unit where
  pre := fun h => -(2^31 : Int) ≤ i ∧ i < 2^31 ∧ sep m (S.stackrep xs p) M.memMgr h
  post := fun _ => sep m (S.stackrep (i :: xs) p) M.memMgr

/-!
`popSpec`의 사전조건은 비어 있지 않은 스택 `i :: xs`를 기술한다. 따라서 클라이언트는 빈 스택에 `pop`을 호출할 수 없다. 사후조건은
힙뿐 아니라 반환값 `r`도 다룬다.
-/

def popSpec (M : MallocFreeAPD m) (S : StackAPD m) (p : Nat) (i : Int)
    (xs : List Int) : Contract H Int where
  pre := sep m (S.stackrep (i :: xs) p) M.memMgr
  post := fun r h => r = i ∧ sep m (S.stackrep xs p) M.memMgr h

/-!
이제 스택의 추상 명세 인터페이스는 외부에 공개하는 함수 명세를 모은 것이다. 타입 `StackASI`는 어떤 함수가 있고 각 함수의
매개변수가 무엇인지 정하고, `stackASI`가 위의 명세로 그 자리를 채운다. 세 명세가 모두 같은 `S`를 사용하므로 `newstack`이 만든 스택을
`push`와 `pop`에 넘길 수 있다.
-/

structure StackASI (H : Type) where
  newstack : Contract H Nat
  push : Nat → Int → List Int → Contract H Unit
  pop : Nat → Int → List Int → Contract H Int

def stackASI (M : MallocFreeAPD m) (S : StackAPD m) : StackASI H :=
  ⟨newstackSpec M S, pushSpec M S, popSpec M S⟩

/-!
`stackASI`가 두 APD를 매개변수로 받는다는 점도 기억하자.
-/

#check @stackASI
-- ==> @stackASI : {H : Type} → {m : Memory H} → MallocFreeAPD m → StackAPD m → StackASI H

/-!
인터페이스에 없는 것도 살펴보자. `stack2.c`의 내부 함수 `surely_malloc`은 들어 있지 않다. 클라이언트에게는 이 함수의 명세가 없으므로
증명에서 사용할 수 없다.

## 다음 장: `ch12_Spec_triang`
-/

end VC.Spec_stack
