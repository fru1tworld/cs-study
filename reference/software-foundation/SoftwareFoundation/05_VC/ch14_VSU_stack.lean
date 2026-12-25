import SoftwareFoundation.«05_VC».ch11_Spec_stack

/-!
# 검증 단위로 구성한 스택 모듈

## C 프로그램

### stack2.c

`stack2.c`는 `stack.c`를 조금 수정한 모듈이다. ASI 모듈 인터페이스에 공개하지 않는 내부 함수의 처리 방법을 보여 주기 위해
`surely_malloc`이라는 내부 함수를 사용한다.

```c
#include <stddef.h>
#include "stdlib.h"
#include "stack2.h"

struct cons { int value; struct cons *next; };

struct stack { struct cons *top; };

void *surely_malloc (size_t n) {
  void *p = malloc(n);
  if (!p) exit(1);
  return p;
}

struct stack *newstack(void) {
  struct stack *p;
  p = (struct stack * ) surely_malloc(sizeof (struct stack));
  p->top = NULL;
  return p;
}

void push (struct stack *p, int i) {
  struct cons *q;
  q = (struct cons * ) surely_malloc(sizeof (struct cons));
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

## 단위 구성하기

이제 모듈별 구현을 다룰 수 있다. 각 모듈에 대해 “가져온 함수들이 각자의 명세를 만족하면 공개하는 함수들도 각자의 명세를 만족한다”는
꼴의 정리를 하나씩 만든다.

각 파일에서 호출하는 함수에 대해 사용하는 것은 추상 명세 인터페이스(ASI)뿐이고 구현은 사용하지 않는다. 즉 모듈의 증명은 다른
모듈의 구현이나 증명 방식에 의존하지 않고 그 인터페이스에만 의존한다. 이 파일은 이 모듈의 인터페이스인 `ch11_Spec_stack`을 가져오고,
이를 통해 라이브러리의 인터페이스인 `ch13_Spec_stdlib`를 가져온다. `ch16_VSU_stdlib`나 `ch18_VSU_stdlib2`는 가져오지 않는다.

이어지는 내용은 C 코드가 아니라 `stack2.c`의 _모델_에 관한 것이다. 함수 본문은 같은 순서로 같은 호출과 메모리 접근을 하는 Lean 관계로
직접 옮긴다. 메모리 접근이 하는 일은 가정으로 둔 규칙으로 기술한다. 네 함수의 본문 증명은 연습문제로 두고, 모듈의 정확성은 이로부터
이끌어 낸다.
-/

namespace VC.VSU_stack

open VC.Spec_stdlib VC.Spec_stack
variable {H : Type} {m : Memory H}

/-!
모듈마다 서로 다른 struct와 union을 정의할 수 있으므로 `struct cons`와 `struct stack`의 메모리 배치는 이 모듈에 속한다. `Fields`에는
필요한 것을 모은다. 내용을 정하지 않은 저장 영역을 나타내는 `Layout`과, 필드를 초기화한 구조체를 나타내는 단언이 구조체마다 하나씩
있다. `consAt p i q`는 주소 `p`에 `value`가 `i`이고 `next`가 `q`인 `struct cons`가 있다는 뜻이고, `stackAt p q`는 주소 `p`에 `top`이
`q`인 `struct stack`이 있다는 뜻이다.
-/

structure Fields (H : Type) where
  consLayout : Layout H
  stackLayout : Layout H
  consAt : Nat → Int → Nat → Assertion H
  stackAt : Nat → Nat → Assertion H

/-!
ASI는 자신이 사용하는 APD를 매개변수로 받는다. 스택 ASI가 받는 매개변수는 `M : MallocFreeAPD m`과 `S : StackAPD m`이었다. 스택
구현에 관한 증명에서도 같은 두 APD를 사용한다. `M`은 이전처럼 매개변수로 받는다. 반면 `StackAPD`는 매개변수가 아니다. 그 값을 이
파일에서 직접 만든다.

## 먼저 APD의 값 만들기

### 연습문제: 별 2개, 표준 (STACK)

이제 `StackAPD m` 타입의 값을 만들 차례다. 이를 위해 `ch03_Verif_stack`에서와 같은 표현 술어가 필요하다. 스택은 연결 리스트를
가리키는 헤더 레코드다. 이 판에는 정의와 증명이 이미 작성되어 있다. 아래 증명을 읽기 전에 가려 두고 직접 해 보자. 모두 리스트를
경우로 나눈 다음 분리 결합을 풀어 헤치는 증명이다.

`listrep M f xs p`는 주소 `p`에서 내용이 `xs`인 연결 리스트가 시작된다는 뜻이다. 빈 리스트는 널 포인터이고 메모리를 소유하지
않는다. 비어 있지 않은 리스트는 첫 셀의 토큰, 첫 셀, 나머지 리스트를 소유한다. 나머지 리스트의 주소 `q`는 존재 양화사로 감춘다.
-/

def listrep (M : MallocFreeAPD m) (f : Fields H) : List Int → Nat → Assertion H
  | [], p => fun h => p = 0 ∧ m.emp h
  | x :: xs, p => fun h => ∃ q, sep m (sep m (mallocToken M f.consLayout p)
      (f.consAt p x q)) (listrep M f xs q) h

/-!
스택은 이런 리스트를 가리키는 필드를 가진 헤더 레코드다. 헤더의 토큰도 함께 소유한다.
-/

def stack (M : MallocFreeAPD m) (f : Fields H) (xs : List Int) (p : Nat) : Assertion H :=
  fun h => ∃ q, sep m (sep m (mallocToken M f.stackLayout p) (f.stackAt p q))
    (listrep M f xs q) h

/-!
`stack`으로 `StackAPD`를 만들려면 인터페이스가 클라이언트에게 약속한 두 가지 사실을 제공해야 한다. `stackAPD`가 이 조각들을 하나로
묶는다.
-/

def stackAPD (M : MallocFreeAPD m) (f : Fields H)
    (localFacts : ∀ xs p h, stack M f xs p h → p ≠ 0)
    (valid : ∀ xs p, Entails (stack M f xs p) (m.validPointer p)) : StackAPD m :=
  ⟨stack M f, localFacts, valid⟩

/-!
두 사실은 필드에 관한 다음 규칙에서 나온다. 필드를 초기화한 레코드는 널이 아닌 유효한 주소에 있다. 널은 빈 힙에서 유효하다. 힙의
일부에서 유효한 포인터는 전체 힙에서도 유효하다.
-/

structure FieldRules (m : Memory H) (f : Fields H) : Prop where
  consPtr : ∀ p i q h, f.consAt p i q h → p ≠ 0 ∧ m.validPointer p h
  stackPtr : ∀ p q h, f.stackAt p q h → p ≠ 0 ∧ m.validPointer p h
  nullValid : ∀ h, m.emp h → m.validPointer 0 h
  validLeft : ∀ p a b h, m.split a b h → m.validPointer p a → m.validPointer p h
  validRight : ∀ p a b h, m.split a b h → m.validPointer p b → m.validPointer p h

/-!
먼저 `listrep`의 두 성질을 보인다. 포인터가 널인 것과 리스트가 빈 것은 동치이고, 그 포인터는 유효하다.
-/

theorem listrepLocalProp (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) (h : H) (rep : listrep M f xs p h) : p = 0 ↔ xs = [] := by
  cases xs with
  | nil => exact ⟨fun _ => rfl, fun _ => rep.1⟩
  | cons x xs =>
    obtain ⟨q, a, b, _, ha, _⟩ := rep
    obtain ⟨a₁, a₂, _, _, field⟩ := ha
    have nonnull := (laws.consPtr p x q a₂ field).1
    simp [nonnull]

theorem listrepValidPointer (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) : Entails (listrep M f xs p) (m.validPointer p) := by
  intro h rep
  cases xs with
  | nil =>
    obtain ⟨rfl, he⟩ := rep
    exact laws.nullValid h he
  | cons x xs =>
    obtain ⟨q, a, b, outer, ha, _⟩ := rep
    obtain ⟨a₁, a₂, inner, _, field⟩ := ha
    exact laws.validLeft p a b h outer
      (laws.validRight p a₁ a₂ a inner (laws.consPtr p x q a₂ field).2)

/-!
이어서 `stack`에 대한 두 사실을 보인다.
-/

theorem stackPointerFacts (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f)
    (xs : List Int) (p : Nat) (h : H) (rep : stack M f xs p h) :
    p ≠ 0 ∧ m.validPointer p h := by
  obtain ⟨q, a, b, outer, ha, _⟩ := rep
  obtain ⟨a₁, a₂, inner, _, field⟩ := ha
  obtain ⟨nonnull, valid⟩ := laws.stackPtr p q a₂ field
  exact ⟨nonnull, laws.validLeft p a b h outer (laws.validRight p a₁ a₂ a inner valid)⟩

/-!
`stack` 술어와 그에 대한 두 사실을 하나로 묶으면 `StackAPD m` 타입의 값 `STACK`을 만들 수 있다.
-/

def STACK (M : MallocFreeAPD m) (f : Fields H) (laws : FieldRules m f) : StackAPD m :=
  stackAPD M f (fun xs p h rep => (stackPointerFacts M f laws xs p h rep).1)
    (fun xs p h rep => (stackPointerFacts M f laws xs p h rep).2)

/-!
## 밖에서 본 공개 함수

`StackCalls`는 공개 함수 세 개의 동작을 호출 전후 힙 사이의 관계로 모은 것이다. `Implements run api`는 이 동작들이 인터페이스의
계약을 만족한다는 뜻이다.
-/

structure StackCalls (H : Type) where
  newstack : Returns H Nat
  push : Nat → Int → Returns H Unit
  pop : Nat → Returns H Int

structure Implements (run : StackCalls H) (api : StackASI H) : Prop where
  newstack : CorrectReturn run.newstack api.newstack
  push : ∀ p i xs, CorrectReturn (run.push p i) (api.push p i xs)
  pop : ∀ p i xs, CorrectReturn (run.pop p) (api.pop p i xs)

/-!
클라이언트는 표현 술어의 정의를 펼치지 않고도 이 연산들을 사용할 수 있다. 다음 예에서 클라이언트는 수 하나를 넣었다가 다시 꺼낸다.
이 증명은 _모든_ `S : StackAPD m`과 모든 인터페이스 구현에 대해 성립한다. 여기서 `S.stackrep`은 이름일 뿐이다.
-/

example (M : MallocFreeAPD m) (S : StackAPD m) (run : StackCalls H)
    (api : Implements run (stackASI M S)) (p : Nat) (i r : Int) (xs : List Int)
    (lower : -(2^31 : Int) ≤ i) (upper : i < 2^31) (h₀ h₁ h₂ : H)
    (before : sep m (S.stackrep xs p) M.memMgr h₀)
    (push : run.push p i h₀ () h₁) (pop : run.pop p h₁ r h₂) :
    r = i ∧ sep m (S.stackrep xs p) M.memMgr h₂ :=
  api.pop p i xs h₁ r h₂ (api.push p i xs h₀ () h₁ ⟨lower, upper, before⟩ push) pop

/-!
이 장의 나머지는 안쪽을 다룬다. 세 함수의 본문을 정하고, 이들이 `stackASI M (STACK M f laws)`를 구현한다는 것을 보인다.

## 내부 함수

각 내부 함수에도 명세가 필요하다. 공개 함수의 명세는 `ch11_Spec_stack` 같은 ASI에 두지만 내부 함수의 명세는 이 파일에 둔다.
`surely_malloc`은 널을 반환하지 않으므로 사후조건에서 경우를 나눌 필요가 없다. `newstack`과 `push`가 사용하는 방식에 맞추어 메모리
배치 `t`를 기준으로 명세를 쓴다.
-/

def surelyMallocSpec (M : MallocFreeAPD m) (t : Layout H) : Contract H Nat where
  pre := (mallocTyped M t).pre
  post := fun p => sep m M.memMgr (sep m (mallocToken M t p) (t.dataAt p))

/-!
## 프레임

`push`가 `surely_malloc`을 호출할 때 힙에는 메모리 관리자뿐 아니라 스택도 있다. 그런데 `surely_malloc`의 계약은 메모리 관리자만
다룬다. 분리 논리에서 이 간격을 메우는 것이 _프레임 규칙_이다. 함수의 사전조건이 언급하지 않는 부분은 함수가 건드리지 않는다. 힙의
나머지 부분, 즉 _프레임_에 관한 단언을 `F`라고 하면 이를 양쪽 조건에 더할 수 있다.
-/

def withFrame (m : Memory H) {R : Type} (c : Contract H R) (F : Assertion H) : Contract H R where
  pre := sep m c.pre F
  post := fun r => sep m (c.post r) F

/-!
C용 프로그램 논리에서는 모든 C 문장이 프레임 규칙을 지키므로 이 규칙이 정리로 증명된다. 이 모델에서 함수의 동작은 임의의 관계여서
규칙이 깨질 수도 있다. 그래서 프레임 규칙을 계약을 만족한다는 말의 뜻에 포함한다. `Framed m run c`는 어떤 프레임이 있어도 `run`이
`c`를 만족한다는 뜻이다.
-/

def Framed (m : Memory H) {R : Type} (run : Returns H R) (c : Contract H R) : Prop :=
  ∀ F, CorrectReturn run (withFrame m c F)

/-!
프레임을 다루려면 분리 결합을 재배열할 수 있어야 하고, 그러려면 `split`에 관한 법칙이 필요하다. 주소에서 값으로 가는 유한 사상과
서로소 합집합으로 만든 보통의 힙에서는 이 법칙들이 성립한다.
-/

structure SplitLaws (m : Memory H) : Prop where
  comm : ∀ a b h, m.split a b h → m.split b a h
  assoc : ∀ a b c ab h, m.split a b ab → m.split ab c h →
    ∃ bc, m.split b c bc ∧ m.split a bc h
  empLeft : ∀ a b h, m.split a b h → m.emp a → b = h
  empIntro : ∀ h, ∃ e, m.emp e ∧ m.split e h h

/-!
이 법칙들로부터 `sep`의 대수 법칙을 얻는다. 단언은 `Prop`으로 가는 함수이므로, 같은 힙에서 성립하는 두 단언은 `funext`와 `propext`에
의해 서로 _같다_. 그래서 대수 법칙을 등식으로 쓸 수 있다.
-/

theorem sepComm (laws : SplitLaws m) (P Q : Assertion H) : sep m P Q = sep m Q P := by
  funext h
  apply propext
  constructor
  all_goals
    rintro ⟨a, b, hab, ha, hb⟩
    exact ⟨b, a, laws.comm a b h hab, hb, ha⟩

theorem sepAssoc (laws : SplitLaws m) (P Q R : Assertion H) :
    sep m (sep m P Q) R = sep m P (sep m Q R) := by
  have regroup : ∀ P Q R : Assertion H,
      Entails (sep m (sep m P Q) R) (sep m P (sep m Q R)) := by
    rintro P Q R h ⟨ab, c, outer, ⟨a, b, inner, ha, hb⟩, hc⟩
    obtain ⟨bc, hbc, whole⟩ := laws.assoc a b c ab h inner outer
    exact ⟨a, bc, whole, ha, b, c, hbc, hb, hc⟩
  funext h
  apply propext
  constructor
  · exact regroup P Q R h
  · intro hh
    rw [sepComm laws P, sepComm laws Q] at hh
    have := regroup R Q P h hh
    rwa [sepComm laws R, sepComm laws Q] at this

theorem sepLeftComm (laws : SplitLaws m) (P Q R : Assertion H) :
    sep m P (sep m Q R) = sep m Q (sep m P R) := by
  rw [← sepAssoc laws, sepComm laws P Q, sepAssoc laws]

/-!
이 세 등식을 `simp`에 주면 같은 단언들을 어떻게 배열했든 같은 순서로 정리할 수 있다. 분리 논리 도구에서 ‘cancel’ 전술이 하는 일을
이렇게 처리한다.
-/

example (laws : SplitLaws m) (P Q R S : Assertion H) (h : H)
    (before : sep m (sep m P Q) (sep m R S) h) : sep m (sep m S P) (sep m Q R) h := by
  simpa only [sepAssoc laws, sepComm laws, sepLeftComm laws] using before

/-!
빈 힙은 `sep`의 항등원이다. 명제와 존재 양화사는 결합 밖으로 꺼낼 수 있다. 사후조건의 `r = i`나 `listrep`에 감춰진 주소를 꺼낼 때
필요하다.
-/

theorem empSep (laws : SplitLaws m) (P : Assertion H) : sep m m.emp P = P := by
  funext h
  apply propext
  constructor
  · rintro ⟨e, b, hab, he, hb⟩
    exact laws.empLeft e b h hab he ▸ hb
  · intro hp
    obtain ⟨e, he, split⟩ := laws.empIntro h
    exact ⟨e, h, split, he, hp⟩

theorem sepPure {P : Prop} {A F : Assertion H} {h : H} :
    sep m (fun h => P ∧ A h) F h ↔ P ∧ sep m A F h := by
  constructor
  · rintro ⟨a, b, hab, ⟨hp, ha⟩, hb⟩
    exact ⟨hp, a, b, hab, ha, hb⟩
  · rintro ⟨hp, a, b, hab, ha, hb⟩
    exact ⟨a, b, hab, ⟨hp, ha⟩, hb⟩

theorem sepExists {A : Type} {P : A → Assertion H} {F : Assertion H} {h : H} :
    sep m (fun h => ∃ x, P x h) F h ↔ ∃ x, sep m (P x) F h := by
  constructor
  · rintro ⟨a, b, hab, ⟨x, ha⟩, hb⟩
    exact ⟨x, a, b, hab, ha, hb⟩
  · rintro ⟨x, a, b, hab, ha, hb⟩
    exact ⟨a, b, hab, ⟨x, ha⟩, hb⟩

/-!
마지막으로 `Framed`를 사용하는 두 가지 방법이다. 빈 프레임을 넣으면 평범한 정확성을 얻는다. `Framed.call`은 본문 중간에서 함수를
호출할 때 쓰는 규칙이다. 현재 단언 `P`를 사전조건과 직접 고른 프레임 `F`로 나눌 수 있어야 하며, 호출이 끝나면 사후조건과 같은
프레임을 얻는다.
-/

theorem Framed.correct (laws : SplitLaws m) {R : Type} {run : Returns H R} {c : Contract H R}
    (framed : Framed m run c) : CorrectReturn run c := by
  intro h r h' pre step
  have before : sep m c.pre m.emp h := by
    rw [sepComm laws, empSep laws]
    exact pre
  have after : sep m (c.post r) m.emp h' := framed m.emp h r h' before step
  rwa [sepComm laws, empSep laws] at after

theorem Framed.call {R : Type} {run : Returns H R} {c : Contract H R} (framed : Framed m run c)
    (F : Assertion H) {P : Assertion H} (split : Entails P (sep m c.pre F))
    {h h' : H} {r : R} (before : P h) (step : run h r h') : sep m (c.post r) F h' :=
  framed F h r h' (split h before) step

/-!
## 함수 본문의 Lean 모델

### 가져오는 함수

이 모듈이 가져오는 것은 라이브러리의 함수들이다. `ImportsCorrect`는 이들에 대한 가정이다. 어떤 프레임에서도 라이브러리의 ASI를
만족한다는 것이다. 본문 증명에서 `malloc`, `free`, `exit`에 대해 쓸 수 있는 사실은 이것뿐이다.
-/

structure StackImports (H : Type) where
  malloc : Int → Returns H Nat
  free : Nat → Returns H Unit
  exit : Int → Returns H Unit

structure ImportsCorrect (m : Memory H) (imp : StackImports H) (api : MallocFreeASI H) : Prop where
  malloc : ∀ n, Framed m (imp.malloc n) (api.malloc n)
  free : ∀ n p, Framed m (imp.free p) (api.free n p)
  exit : ∀ n, Framed m (imp.exit n) (api.exit n)

/-!
### 메모리 접근

함수 본문에서는 필드를 읽고 쓰기도 한다. `FieldAccess`는 이 연산들에 이름을 붙이고, `AccessRules`는 각 연산이 하는 일을 정한다. 한
가지를 단순화했다. 새 셀을 초기화하는 두 대입 `q->value = i; q->next = ...;`는 `setCons` 한 단계로 나타낸다.
-/

structure FieldAccess (H : Type) where
  getTop : Nat → Returns H Nat
  setTop : Nat → Nat → Returns H Unit
  getValue : Nat → Returns H Int
  getNext : Nat → Returns H Nat
  setCons : Nat → Int → Nat → Returns H Unit

/-!
읽기는 레코드를 그대로 두고 필드의 내용을 반환한다. 쓰기는 필드를 바꾼다. `initTop`과 `initCons`는 새로 할당해 이전 내용이 정해지지
않은 저장 영역에 쓰는 경우다. 마지막 규칙은 셀의 내용을 잊는다. `pop`이 셀을 `free`에 돌려주기 전에 이 규칙이 필요하다.
-/

structure AccessRules (m : Memory H) (f : Fields H) (acc : FieldAccess H) : Prop where
  getTop : ∀ p q, Framed m (acc.getTop p)
    ⟨f.stackAt p q, fun r h => r = q ∧ f.stackAt p q h⟩
  initTop : ∀ p q, Framed m (acc.setTop p q)
    ⟨f.stackLayout.dataAt p, fun _ => f.stackAt p q⟩
  setTop : ∀ p old q, Framed m (acc.setTop p q)
    ⟨f.stackAt p old, fun _ => f.stackAt p q⟩
  getValue : ∀ p x q, Framed m (acc.getValue p)
    ⟨f.consAt p x q, fun r h => r = x ∧ f.consAt p x q h⟩
  getNext : ∀ p x q, Framed m (acc.getNext p)
    ⟨f.consAt p x q, fun r h => r = q ∧ f.consAt p x q h⟩
  initCons : ∀ p x q, Framed m (acc.setCons p x q)
    ⟨f.consLayout.dataAt p, fun _ => f.consAt p x q⟩
  consData : ∀ p x q, Entails (f.consAt p x q) (f.consLayout.dataAt p)

/-!
구조체의 메모리 배치가 `ch13_Spec_stdlib`의 규칙과 `mallocTyped` 사전조건의 부대조건을 만족하면 `malloc(sizeof(...))`로 할당할 수
있다. `StackModel`은 이 모듈의 C 쪽에 대해 가정하는 것을 모두 모은 것이다.
-/

structure LayoutReady (m : Memory H) (t : Layout H) : Prop where
  laws : LayoutLaws m t
  lower : 0 ≤ t.size
  upper : t.size ≤ m.maxSize
  legal : t.legal
  aligned : t.aligned

structure StackModel (m : Memory H) (f : Fields H) (acc : FieldAccess H) : Prop where
  splits : SplitLaws m
  fields : FieldRules m f
  access : AccessRules m f acc
  consReady : LayoutReady m f.consLayout
  stackReady : LayoutReady m f.stackLayout

/-!
### 본문

이제 네 함수를 옮긴다. 중간 단계의 힙과 C 함수의 지역 변수는 존재 양화한 변수로 나타낸다. 정의를 C 코드와 한 줄씩 비교해 보자.
-/

def surelyMallocBody (imp : StackImports H) (n : Int) : Returns H Nat := fun h r h' =>
  ∃ p mid, imp.malloc n h p mid ∧ (if p = 0 then imp.exit 1 mid () h' else h' = mid) ∧ r = p

def newstackBody (imp : StackImports H) (f : Fields H) (acc : FieldAccess H) : Returns H Nat :=
  fun h r h' => ∃ p mid, surelyMallocBody imp f.stackLayout.size h p mid ∧
    acc.setTop p 0 mid () h' ∧ r = p

def pushBody (imp : StackImports H) (f : Fields H) (acc : FieldAccess H) (p : Nat) (i : Int) :
    Returns H Unit := fun h _ h' =>
  ∃ q h₁ top h₂ h₃, surelyMallocBody imp f.consLayout.size h q h₁ ∧ acc.getTop p h₁ top h₂ ∧
    acc.setCons q i top h₂ () h₃ ∧ acc.setTop p q h₃ () h'

def popBody (imp : StackImports H) (acc : FieldAccess H) (p : Nat) : Returns H Int :=
  fun h r h' => ∃ q h₁ next h₂ h₃ h₄, acc.getTop p h q h₁ ∧ acc.getNext q h₁ next h₂ ∧
    acc.setTop p next h₂ () h₃ ∧ acc.getValue q h₃ r h₄ ∧ imp.free q h₄ () h'

/-!
`stackCalls`는 _공개하는_ 함수 세 개를 묶는다. `surelyMallocBody`는 안에서 쓰이지만 결과의 필드에는 없다.
-/

def stackCalls (imp : StackImports H) (f : Fields H) (acc : FieldAccess H) : StackCalls H :=
  ⟨newstackBody imp f acc, pushBody imp f acc, popBody imp acc⟩

/-!
## 모델의 정확성

### 연습문제: 별 2개, 표준 (stack_bodies)

각 본문이 자신의 명세를 만족함을 증명하자. 각 증명에서는 실행에 관한 전제를 `obtain`으로 풀고 그 단계를 순서대로 따라간다. 단계마다
해당 규칙에 `Framed.call`을 적용한다. 프레임으로는 그 단계가 건드리지 않는 것을 모두 고르고, 현재 단언은 `simpa only`에 `sep` 등식
세 개를 주어 재배열한다.

`surely_malloc`은 크기 기반 명세로 `malloc`을 호출하지만 자신의 명세는 타입 기반이다. 그래서 여기서 `rawToTyped`나
`mallocTypedRefinement`를 사용한다. `p = 0`이면 `exit` 호출로 증명이 끝난다. `exit`의 사전조건이 `m.emp`이므로 메모리 관리자는
프레임에 넣어야 한다. `push`는 스택을 소유한 채 이 함수를 호출하므로 이 명세는 `Framed`로 쓴다.
-/

theorem bodySurelyMalloc (splits : SplitLaws m) (M : MallocFreeAPD m) (imp : StackImports H)
    (lib : ImportsCorrect m imp (mallocFreeASI M)) (t : Layout H) (laws : LayoutLaws m t) :
    Framed m (surelyMallocBody imp t.size) (surelyMallocSpec M t) := by
  sorry

theorem bodyNewstack {f : Fields H} {acc : FieldAccess H} (model : StackModel m f acc)
    (M : MallocFreeAPD m) (imp : StackImports H) (lib : ImportsCorrect m imp (mallocFreeASI M)) :
    CorrectReturn (newstackBody imp f acc) (newstackSpec M (STACK M f model.fields)) := by
  sorry

theorem bodyPush {f : Fields H} {acc : FieldAccess H} (model : StackModel m f acc)
    (M : MallocFreeAPD m) (imp : StackImports H) (lib : ImportsCorrect m imp (mallocFreeASI M))
    (p : Nat) (i : Int) (xs : List Int) :
    CorrectReturn (pushBody imp f acc p i) (pushSpec M (STACK M f model.fields) p i xs) := by
  sorry

theorem bodyPop {f : Fields H} {acc : FieldAccess H} (model : StackModel m f acc)
    (M : MallocFreeAPD m) (imp : StackImports H) (lib : ImportsCorrect m imp (mallocFreeASI M))
    (p : Nat) (i : Int) (xs : List Int) :
    CorrectReturn (popBody imp acc p) (popSpec M (STACK M f model.fields) p i xs) := by
  sorry

/-!
## 단위 완성하기

이제 모듈 전체가 무엇을 달성하는지 적을 수 있다. 정리의 문장은 다음 부분으로 이루어진다.

  - _가져오는 것_: `lib`. `malloc`, `free`, `exit`가 ASI를 만족한다는 가정이다.
  - _프로그램_: `stackCalls imp f acc`. C 메모리에 관한 가정 `model`이 함께 있다.
  - _공개하는 것_: `stackASI M (STACK M f model.fields)`. 클라이언트가 사용하는 인터페이스다.
  - _내부에 두는 것_: `surelyMallocSpec` 등. 문장에는 전혀 나오지 않고 본문 보조정리의 증명에만 쓰인다.

이 스택 모듈 구현에는 전역 변수가 없으므로 초깃값에 관한 부분도 없다. `ch18_VSU_stdlib2`에서는 그런 부분을 볼 수 있다. 이
프로그램은 입출력도 하지 않는다. 입출력이 있다면 명세에서 외부 세계도 기술해야 한다.

증명에서는 공개 함수마다 본문 보조정리를 제출하면 된다.
-/

theorem stackVSU {f : Fields H} {acc : FieldAccess H} (model : StackModel m f acc)
    (M : MallocFreeAPD m) (imp : StackImports H) (lib : ImportsCorrect m imp (mallocFreeASI M)) :
    Implements (stackCalls imp f acc) (stackASI M (STACK M f model.fields)) where
  newstack := bodyNewstack model M imp lib
  push := bodyPush model M imp lib
  pop := bodyPop model M imp lib

/-!
필드마다 어떤 증명을 넣어야 하는지는 쉽게 알 수 있다. 그 자리에 `_`나 `?_`를 적으면 Lean이 빠진 증명의 타입을 보여 준다. 거기에
본문과 계약이 나온다.

여기서 확인되는 것을 정리하면 다음과 같다. 네 연습문제를 풀면, `mallocFreeASI M`을 지키는 모든 라이브러리와 가정을 만족하는 모든 힙
모델에 대해, 이 Lean 관계들의 반환하는 실행은 모두 스택 인터페이스를 지킨다. 실제 C 힙이 `StackModel`을 만족한다는 것과
`stackCalls`가 `stack2.c`를 컴파일한 결과의 동작을 올바르게 기술한다는 것은 증명하지 않는다. 메모리에 잘못 접근하는 실행을 포함해
반환하지 않는 실행은 이 문장의 범위 밖이다.

## 다음 장: `ch15_VSU_triang`
-/

end VC.VSU_stack
