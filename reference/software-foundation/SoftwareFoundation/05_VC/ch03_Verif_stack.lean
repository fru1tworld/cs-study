import SoftwareFoundation.«05_VC».ch13_Spec_stdlib
import SoftwareFoundation.«05_VC».ch02_Verif_reverse

/-!
# 연결 리스트로 구현한 스택 추상 자료형

원래 장은 CompCert의 C 의미론 위에서 동작하는 VST(Verified Software Toolchain)로 C 프로그램의 정확성을
증명한다. Lean에는 두 도구가 모두 없다. 이 판에서는 C 프로그램의 명세를 설명하고, 자료구조와 세 연산을
Lean 모델로 만든 다음 그 모델의 정확성을 증명한다. 모델과 C 코드가 어떻게 대응하는지는 말로 설명할 뿐
증명하지 않는다.
-/

/-!
## C 프로그램

짧은 C 프로그램 `stack.c`를 보자.

```c
#include <stddef.h>

extern void * malloc (size_t n);
extern void free (void *p);
extern void exit(int n);

struct cons {
  int value;
  struct cons *next;
};

struct stack {
  struct cons *top;
};

struct stack *newstack(void) {
  struct stack *p;
  p = (struct stack *) malloc (sizeof (struct stack));
  if (!p) exit(1);
  p->top = NULL;
  return p;
}

void push (struct stack *p, int i) {
  struct cons *q;
  q = (struct cons *) malloc (sizeof (struct cons));
  if (!q) exit(1);
  q->value = i;
  q->next = p->top;
  p->top = q;
}

int pop (struct stack *p) {
  struct cons *q;
  int i;
  q = p->top;
  p->top = q->next;
  i = q->value;
  free(q);
  return i;
}
```

이 프로그램은 스택 추상 자료형(ADT)을 구현한다.

  - 새 스택을 만들려면 `st = newstack();`을 실행한다.
  - 정수 `i`를 스택에 넣으려면 `push(st,i);`를 실행한다.
  - 스택에서 값을 꺼내려면 `i=pop(st);`를 실행한다.

이 스택의 헤더 노드(`struct stack`)는 cons 셀(`struct cons`)로 이루어진 연결 리스트를 가리킨다.
-/

namespace VC.Verif_stack

open VC.Spec_stdlib

/-!
## malloc과 free

C의 malloc/free 라이브러리에서는 `p=malloc(n);`으로 `n`바이트 블록을 가리키는 포인터 `p`를 얻는다.
블록을 다 쓰면 `free(p)`로 해제한다. 그렇다면 `free`는 몇 바이트를 해제해야 하는지 어떻게 알까?

한 가지 방법은 malloc/free 라이브러리가 주소 `p` 바로 앞에 헤더 필드를 하나 더 두는 것이다. 실제
메모리 모습은 다음과 같다.

```
      +-----------+
      | header    |
      +-----------+
  p-->|  zero     |
      +-----------+
      |  one      |
      +-----------+
      |  two      |
      +-----------+
```

이 예에서는 `header=3`이다. 분리 논리로는 두 술어의 분리 논리곱 `token p * data (zero,one,two) p`로
기술할 수 있다. 여기서 `token p`가 나타내는 부분은 다음 그림과 같다.

```
      +-----------+
      | header    |
      +-----------+
  p-->
```

물론 malloc/free 라이브러리가 `p`가 가리키는 영역의 크기를 다른 방식으로 기억할 수도 있다. 따라서
토큰의 표현이 반드시 오프셋 -1의 워드일 필요는 없다. 클라이언트는 토큰을 추상 술어로 다룬다.
`ch13_Spec_stdlib.lean`에서는 구조체 `MallocFreeAPD`의 필드 `token`이 이 술어이고, `mallocToken`은 타입
레이아웃 `t`를 받는 버전이다. `token`은 필드일 뿐이므로, 모든 `M : MallocFreeAPD m`에 대해 성립하는
증명은 크기를 어떻게 기억하는지에 의존할 수 없다.

이제 malloc과 free의 함수 명세는 다음과 같다. `Contract H R`은 힙에 관한 사전조건과, 타입이 `R`인 결과
및 최종 힙에 관한 사후조건으로 이루어진다. 레이아웃 `t`처럼 명세 전체에 걸쳐 양화되는 변수(WITH 변수)는
Lean 정의의 평범한 매개변수가 된다.
-/

/-- 성공한 할당은 데이터 영역과 그 할당을 해제할 권한을 함께 돌려준다. -/
def malloc_spec_example {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H) :
    Contract H Nat where
  pre := fun h => 0 ≤ t.size ∧ t.size ≤ 2^32-1 ∧ t.legal ∧ t.aligned ∧ M.memMgr h
  post := fun p => sep m M.memMgr (typedAllocation M t p)

def free_spec_example {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H) (p : Nat) :
    Contract H Unit where
  pre := sep m M.memMgr (sep m (mallocToken M t p) (t.dataAt p))
  post := fun _ => M.memMgr

/-!
소스 코드가 `malloc(sizeof(t))`를 호출한다면 C 타입 `t`의 레이아웃을 명세에 넘긴다. malloc은
NULL(모델에서는 주소 `0`)을 반환할 수도 있다. 이때 사후조건에서 할당을 나타내는 부분은 빈 힙을 뜻하는
`m.emp`다.
-/

theorem malloc_null {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H) (h : H)
    (failed : (malloc_spec_example M t).post 0 h) : sep m M.memMgr m.emp h := by
  simpa [malloc_spec_example, typedAllocation] using failed

/-!
포인터를 반환하면 `t.dataAt p`와 함께 `mallocToken M t p`도 얻는다. 이 토큰은 잘 보관하자. 나중에 객체를
해제할 때 `free`에 넘겨줘야 한다. 두 부분을 모두 가지고 있으면 malloc에서 받은 것이 그대로 `free`가
요구하는 사전조건이 된다.
-/

theorem malloc_then_free {H : Type} {m : Memory H} (M : MallocFreeAPD m) (t : Layout H)
    (p : Nat) (h : H) (hp : p ≠ 0) (allocated : (malloc_spec_example M t).post p h) :
    (free_spec_example M t p).pre h := by
  simpa [malloc_spec_example, free_spec_example, typedAllocation, hp] using allocated

/-!
술어 `t.dataAt p`는 객체에 저장된 값이 무엇인지 말하지 않는다. `malloc` 직후의 구조체는 아직 초기화되지
않았으므로, 프로그램은 필드에 값을 저장한 다음에야 그 필드를 읽을 수 있다.
-/

/-!
## Lean 모델: 연결 리스트

연결 리스트는 `ch02_Verif_reverse.lean`에서 다룬 것을 그대로 쓴다. `Heap Int`는 노드의 리스트이고 각
노드에는 주소 `address`, 값 `value`, 다음 노드를 가리키는 포인터 `next`가 있다. `listrep il p h`는 `h`의
노드들이 나열된 순서대로 `p`에서 시작해 null로 끝나는 연결 리스트를 이루고 값 `il`을 담고 있다는 뜻이다.
-/

open VC.Verif_reverse (Heap Node listrep validPointer)

example : listrep [5, 6] 100 ([⟨100, 5, 200⟩, ⟨200, 6, 0⟩] : Heap Int) := by simp [listrep]

/-!
분리 논리에서 `stack.c`의 연결 리스트를 나타내는 표현 술어는 다음과 같다.

```
listrep (i :: il') p  =  ∃ y,  token p * node (i, y) p * listrep il' y
listrep []         p  =  (p = 0) ∧ emp
```

모델은 두 가지가 다르다. 첫째, 모델에는 토큰이 없다. 노드가 리스트에 들어 있으면 그 메모리 셀과 셀을
해제할 권한을 모두 가진 것으로 본다. 둘째, 노드와 나머지 리스트를 잇는 분리 논리곱은 노드의 주소가
나머지 부분에 나오지 않는다는 조건으로 나타난다.

#### 연습문제: 별 1개, 표준 (stack_listrep_properties)

프로그램이 포인터를 검사하거나 따라갈 때마다 두 가지 사실이 필요하다. 포인터 `p`가 null인 것은 리스트가
비어 있는 것과 동치다. 첫 번째 정리는 이 사실을 `ch02_Verif_reverse.lean`에서 가져온다. 또한 `p`는 언제나
유효한 포인터, 즉 null이거나 소유한 노드의 주소다. 두 번째 사실의 증명 방법을 떠올려 보자. 필요하면
`ch02_Verif_reverse.lean`에서 어떻게 했는지 다시 살펴보자.
-/

theorem listrep_local_prop (il : List Int) (p : Nat) (h : Heap Int) (hr : listrep il p h) :
    p = 0 ↔ il = [] := VC.Verif_reverse.listrep_local_facts il p h hr

theorem listrep_valid_pointer (il : List Int) (p : Nat) (h : Heap Int) (hr : listrep il p h) :
    validPointer p h := by sorry

/-!
## Lean 모델: 스택

스택 자료구조의 모습은 다음과 같다.

```
      +-----------+
      | token     |
      +-----------+       +---------
  p-->|  top------+---q-->| linked list...
      +-----------+       +---------
```

스택 객체 `p`는 `top` 필드 하나가 있는 헤더 노드를 가리키고 malloc 토큰도 갖는다. `top` 필드의 값은 연결
리스트를 가리키는 어떤 포인터 `q`다. 분리 논리로 쓰면 다음과 같다.

```
stack il p  =  ∃ q,  token p * header q p * listrep il q
```

Lean 모델에서 `Stack` 값은 스택 객체 하나가 소유한 메모리를 모은 것이다. 헤더의 주소, 헤더의 `top` 필드
값, 리스트의 노드들이 들어 있다. 표현 술어 `stack`은 이런 값이 언제 올바른 모양인지, 어떤 추상 리스트를
나타내는지를 말한다. 헤더의 주소는 `0`이 아니어야 하고 헤더는 어떤 노드와도 겹치지 않아야 한다.
-/

structure Stack where
  address : Nat
  top : Nat
  nodes : Heap Int

def stack (contents : List Int) (s : Stack) : Prop :=
  s.address ≠ 0 ∧ s.address ∉ s.nodes.map Node.address ∧ listrep contents s.top s.nodes

example : stack [5, 6] ⟨50, 100, [⟨100, 5, 200⟩, ⟨200, 6, 0⟩]⟩ := by simp [stack, listrep]

/-!
#### 연습문제: 별 1개, 표준 (stack_properties)

`stack`에 대응하는 사실은 `listrep`의 경우보다 간단하다. 스택은 언제나 헤더를 소유하므로 그 주소가 null일
수 없다. 모델에서는 두 사실 모두 표현 술어의 구성 요소다.
-/

theorem stack_local_prop (il : List Int) (s : Stack) (hs : stack il s) : s.address ≠ 0 := hs.1

theorem stack_valid_pointer (il : List Int) (s : Stack) (hs : stack il s) :
    s.address ≠ 0 ∧ s.address ∉ s.nodes.map Node.address := ⟨hs.1, hs.2.1⟩

/-!
## 명세

세 C 함수의 명세는 다음과 같다. 변수 `il`은 스택의 추상적인 내용이고 `i`는 정수, `p`는 헤더의 주소다.
술어 `mem_mgr`는 malloc/free의 내부 상태를 나타낸다. 어느 함수든 malloc이나 free를 호출할 수 있으므로
모든 줄에 나타난다.

| 함수 | 사전조건 | 사후조건 |
| --- | --- | --- |
| `newstack()` | `mem_mgr` | `stack [] p * mem_mgr`를 만족하는 어떤 `p`를 반환한다 |
| `push(p, i)` | `-2^31 ≤ i ≤ 2^31-1`, `stack il p * mem_mgr` | `stack (i :: il) p * mem_mgr` |
| `pop(p)` | `stack (i :: il) p * mem_mgr` | `i`를 반환하고 `stack il p * mem_mgr`가 성립한다 |

`pop`의 사전조건은 스택이 비어 있지 않다는 뜻을 담고 있다. C 코드는 빈 스택인지 검사하지 않으므로 이
사전조건이 없다면 null 포인터를 따라가게 된다.

각 명세는 함수가 사용하는 메모리만 언급한다. 호출자가 소유한 나머지 메모리는 프레임이며 함수는 이를
건드리지 않는다. 그래서 명세에 ‘그 밖에는 아무것도 바뀌지 않는다’고 따로 적을 필요가 없다.
-/

/-!
## 모델의 정확성

추상 자료형(ADT)은 하나의 타입에 표현 방식과 연산 집합을 갖춘 것이다. 클라이언트는 그 표현을 들여다보지
않고 연산만 호출한다. 연산의 구현은 표현을 직접 조작해야 한다.

여기서 `stack`이 추상 자료형이고 연산은 `newstack`, `push`, `pop`이다. 클라이언트가 보는 것은
`stack il p`뿐이다. `il`은 클라이언트가 스택에 넣은 값들의 리스트이고 `p`는 클라이언트가 사용하는 핸들,
즉 스택 표현의 주소다. C에서 추상 리스트 `il`을 단일 연결 리스트, 이중 연결 리스트, 배열, 또는 다른
자료구조로 표현하는지는 알 필요가 없다. 클라이언트는 `stack`의 정의를 결코 펼치지 않는다.

연산은 C로 구현되어 있고, 이 경우 단일 연결 리스트를 직접 조작한다. 따라서 연산의 정확성을 증명하려면
내부 표현을 알아야 한다. 그래서 아래 증명들은 모두 `stack`을 펼치는 것으로 시작한다. `simp [stack]`을
쓰거나, 정의 안쪽을 들여다볼 수 있는 `rcases`나 익명 생성자 `⟨_, _, _⟩`를 쓴다.

먼저 `newstack`이다. 매개변수 `addr`는 malloc이 반환한 포인터를 나타낸다.
-/

def newstack (addr : Nat) : Stack := ⟨addr, 0, []⟩

theorem newstack_spec (addr : Nat) (ha : addr ≠ 0) : stack [] (newstack addr) := by
  simp [stack, newstack, listrep, ha]

/-!
다음은 `push`다. 여기서도 `fresh`는 malloc이 반환한 주소다. malloc의 사후조건에서는 새 노드가 헤더나 기존
노드와 겹치지 않는다는 사실이 분리 논리곱으로 주어진다. 모델에서는 이것이 가정 `hs`와 `hf`가 된다.
-/

def push (s : Stack) (fresh : Nat) (v : Int) : Stack :=
  ⟨s.address, fresh, ⟨fresh, v, s.top⟩ :: s.nodes⟩

theorem push_spec (s : Stack) (il : List Int) (v : Int) (fresh : Nat)
    (h : stack il s) (hn : fresh ≠ 0) (hs : s.address ≠ fresh)
    (hf : fresh ∉ s.nodes.map Node.address) : stack (v :: il) (push s fresh v) := by
  rcases h with ⟨ha, hns, hr⟩
  exact ⟨ha, by simpa [push] using And.intro hs hns, hn, rfl, rfl, hf, hr⟩

/-!
모델의 값은 범위 제한이 없는 정수이므로 `push_spec`에는 사전조건 `-2^31 ≤ i ≤ 2^31-1`에 해당하는 것이
없다. C 함수에서는 이 조건이 노드에 저장된 `int`가 `i`를 정확히 나타내도록 보장한다.

마지막은 `pop`이다. 꺼낼 노드가 없으면 `none`을 반환한다. 정리는 사전조건이 성립하면 그런 일이 없다는
것도 함께 말한다.
-/

def pop (s : Stack) : Option (Int × Stack) :=
  match s.nodes with
  | [] => none
  | n :: rest => some (n.value, ⟨s.address, n.next, rest⟩)

theorem pop_spec (x : Int) (xs : List Int) (s : Stack) (h : stack (x :: xs) s) :
    ∃ rest, pop s = some (x, rest) ∧ stack xs rest := by
  rcases s with ⟨a, t, ns⟩
  cases ns with
  | nil => exact False.elim h.2.2
  | cons n ns =>
    rcases h with ⟨ha, hns, _, _, hv, _, ht⟩
    refine ⟨⟨a, n.next, ns⟩, ?_, ha, ?_, ht⟩
    · simp [pop, hv]
    · intro hm
      exact hns (List.mem_cons_of_mem _ hm)

/-!
클라이언트는 이 세 정리만으로 추론한다. 예를 들어 값을 넣은 직후에 꺼내면 넣은 값과 원래 내용이
돌아온다. 아래 증명은 `stack`의 안쪽을 전혀 들여다보지 않는다.
-/

theorem push_pop (s : Stack) (il : List Int) (v : Int) (fresh : Nat)
    (h : stack il s) (hn : fresh ≠ 0) (hs : s.address ≠ fresh)
    (hf : fresh ∉ s.nodes.map Node.address) :
    ∃ rest, pop (push s fresh v) = some (v, rest) ∧ stack il rest :=
  pop_spec v il (push s fresh v) (push_spec s il v fresh h hn hs hf)

#eval (pop (push (push (newstack 50) 100 7) 200 8)).map Prod.fst
-- ==> some 8

/-!
### C 코드에 더 가까운 모델

위의 `pop`은 리스트의 첫 노드를 그냥 꺼내지만, C 코드는 포인터 `p->top`을 따라가서 그 주소의 셀을
해제한다. 또 C 함수 `newstack`과 `push`는 malloc이 NULL을 반환했는지 검사한다. 다음 버전에서는 이
단계들이 드러난다. `loadNode p h`는 주소 `p`의 노드를 읽고 `freeNode p h`는 그 노드를 반납한다. `none`은
`exit`를 호출했거나 잘못된 포인터 때문에 더 진행할 수 없는 실행을 뜻한다.
-/

def loadNode (p : Nat) (h : Heap Int) : Option (Node Int) :=
  h.find? fun n => n.address == p

def freeNode (p : Nat) (h : Heap Int) : Heap Int :=
  h.eraseP fun n => n.address == p

def newstackC (addr : Nat) : Option Stack :=
  if addr = 0 then none else some (newstack addr)

def pushC (s : Stack) (addr : Nat) (v : Int) : Option Stack :=
  if addr = 0 then none else some (push s addr v)

def popC (s : Stack) : Option (Int × Stack) := do
  let q ← loadNode s.top s.nodes
  return (q.value, ⟨s.address, q.next, freeNode s.top s.nodes⟩)

/-!
표현 술어가 성립하지 않으면 두 버전의 결과가 다를 수 있다. 다음 예에서는 노드가 순회 순서대로 나열되어
있지 않다. `popC`는 포인터를 따라가지만 `pop`은 그렇지 않다.
-/

#eval (popC ⟨50, 200, [⟨100, 7, 0⟩, ⟨200, 8, 100⟩]⟩).map Prod.fst
-- ==> some 8

#eval (pop ⟨50, 200, [⟨100, 7, 0⟩, ⟨200, 8, 100⟩]⟩).map Prod.fst
-- ==> some 7

/-!
아래 연습문제에서 가정 `returns`는 호출이 정상적으로 반환했다는 뜻이다. malloc이 실패해 프로그램이
종료한 실행은 다루지 않는다. 명세는 최종 상태가 있을 때만 그 상태에 관해 약속한다. 이를 부분 정확성이라고
한다.

힌트: 각 증명을 시작할 때 가장 먼저 `stack`을 펼치자.

#### 연습문제: 별 2개, 표준 (body_pop)

마지막 항은 핸들이 바뀌지 않는다는 뜻이다. C 함수는 헤더를 그 자리에서 수정한다.
-/

theorem body_pop (i : Int) (il : List Int) (s : Stack) (h : stack (i :: il) s) :
    ∃ s', popC s = some (i, s') ∧ stack il s' ∧ s'.address = s.address := by sorry

/-!
#### 연습문제: 별 2개, 표준 (body_push)
-/

theorem body_push (s s' : Stack) (il : List Int) (v : Int) (addr : Nat) (h : stack il s)
    (hs : s.address ≠ addr) (hf : addr ∉ s.nodes.map Node.address)
    (returns : pushC s addr v = some s') :
    stack (v :: il) s' ∧ s'.address = s.address := by sorry

/-!
#### 연습문제: 별 2개, 표준 (body_newstack)
-/

theorem body_newstack (addr : Nat) (s : Stack) (returns : newstackC addr = some s) :
    stack [] s ∧ s.address = addr := by sorry

/-!
### 이 장에서 보인 것

이 장의 정리들은 Lean 함수 `newstack`, `push`, `pop`과 그 변형에 관한 것이다. 표현 술어와 명세가 서로
맞물리며 포인터를 올바르게 갱신한다는 것을 보여 준다. `stack.c`가 이 함수들과 똑같이 동작한다는 것까지
보이지는 않는다. 정수 오버플로, 구조체의 메모리 배치, malloc 라이브러리 자체는 모델 밖에 있다.
-/

end VC.Verif_stack
