import Std

/-!
# 외부 함수 malloc, free, exit의 명세

이 장에서는 메모리 관리자의 함수 `malloc`과 `free`, 그리고 `exit`의 명세를 작성한다. Lean 코드는 세 부분이다. 힙에 관한 단언을 적는
데 쓰는 기본 정의, 라이브러리의 추상 술어와 계약, 그리고 _크기_로 쓴 계약을 _타입_으로 쓴 계약에 맞출 수 있다는 증명이다. 함수
본문의 모델은 없다. 구현은 `ch16_VSU_stdlib`와 `ch18_VSU_stdlib2`에서 다룬다.
-/

namespace VC.Spec_stdlib

/-!
## 힙과 단언

_단언_은 힙의 성질이다. `Entails P Q`는 `P`를 만족하는 모든 힙이 `Q`도 만족한다는 뜻이다.
-/

abbrev Assertion (Heap : Type) := Heap → Prop
abbrev Entails {Heap : Type} (P Q : Assertion Heap) := ∀ h, P h → Q h

/-!
힙이 무엇인지는 정하지 않는다. 타입 `Heap`은 매개변수이고, `Memory Heap`은 명세에 나오는 힙 연산을 모은 것이다.

  - `emp`는 빈 힙에서 성립한다.
  - `split a b h`는 `h`가 서로 겹치지 않는 `a`와 `b`를 합한 힙이라는 뜻이다.
  - `validPointer p`는 그 힙에서 `p`가 유효한 포인터이거나 널이라는 뜻이다.
  - `mallocCompatible n p`는 `p`에 `n`바이트 블록을 둘 수 있을 만큼 `p`의 정렬이 맞고 `n`이 작다는 뜻이다.
  - `memoryBlock n p`는 주소 `p`부터 `n`바이트로만 이루어진 힙에서 성립한다. 내용은 정하지 않는다.
  - `maxSize`는 C 타입 `size_t`에 들어가는 가장 큰 수다.

주소는 자연수로 나타내고 주소 `0`은 `NULL`을 뜻한다.
-/

structure Memory (Heap : Type) where
  emp : Assertion Heap
  split : Heap → Heap → Heap → Prop
  validPointer : Nat → Assertion Heap
  mallocCompatible : Int → Nat → Prop
  memoryBlock : Int → Nat → Assertion Heap
  maxSize : Int

/-!
`Memory`는 이 연산들의 _타입_만 정한다. 위의 설명은 우리가 의도한 뜻일 뿐이고, 예를 들어 `split`이 교환법칙을 만족한다는 사실을
Lean은 모른다. 증명에 그런 법칙이 필요하면 전제로 적는다.

`split`으로부터 분리 논리의 _분리 결합_을 정의할 수 있다. 보통 `P * Q`로 쓰는 연산이다.
-/

def sep {H : Type} (m : Memory H) (P Q : Assertion H) : Assertion H :=
  fun h => ∃ a b, m.split a b h ∧ P a ∧ Q b

/-!
## 추상 술어 선언

이 책의 앞부분(`ch03_Verif_stack`, `ch04_Verif_triang` 등)에서는 C 프로그램 전체를 한 파일에 두었다. 이런 프로그램이
`malloc(sizeof(struct cons))`로 레코드를 할당할 때는 `malloc`의 명세도 _타입_ `struct cons`를 기준으로 쓰는 것이 자연스럽다. “이
블록은 `malloc`에서 받은 것이며 `free`에 돌려줄 수 있다”는 술어인 _토큰_도 마찬가지다.

그런데 C 프로그램을 모듈로 나누면 `.c` 파일마다 struct와 union 타입이 다를 수 있다. 타입 이름의 뜻은 그 이름을 쓴 파일에 달려 있고,
라이브러리는 모든 모듈의 타입이 같다고 가정할 수 없다. 토큰이 실제로 알아야 하는 것은 블록의 바이트 수다. 그래서 먼저 객체의
_크기_에만 의존하는 기본형 토큰을 정의한다. 뒤에서는 각 모듈 안에서 타입 기반의 토큰을 어떻게 다시 얻는지 살펴본다.

메모리 관리자 APD에는 `memMgr`와 `token`이라는 두 추상 술어가 있다. `memMgr`는 메모리 관리자가 유지하는 가용 블록 목록의 상태를
나타낸다. `free(p)`를 호출하면 주소 `p`의 메모리 블록이 이 목록이나 그에 준하는 자료구조로 돌아가고, `malloc(n)`을 호출하면 목록에서
블록 하나를 꺼낸다고 생각하면 된다. 가용 목록을 실제로 어떻게 표현하는지는 라이브러리 내부에서만 알면 되므로 추상 술어로 둔다.

나머지 두 필드는 클라이언트가 사용할 수 있는 사실이다. `valid`는 블록에 바이트가 하나도 없을 때 토큰만으로도 주소가 유효한
포인터임을 알 수 있다는 뜻이다. `n > 0`이면 블록 자체에서 이미 알 수 있다. `compatible`은 `p`에 있는 `n`바이트 블록의 토큰이 그런
블록을 둘 수 있는 주소에만 존재한다는 뜻이다.
-/

structure MallocFreeAPD {H : Type} (m : Memory H) where
  memMgr : Assertion H
  token : Int → Nat → Assertion H
  valid : ∀ n p, n ≤ 0 → Entails (token n p) (m.validPointer p)
  compatible : ∀ n p h, token n p h → m.mallocCompatible n p

/-!
## 계약

함수 명세는 사전조건과 사후조건으로 이루어진다. 사후조건은 호출의 결과에도 의존한다. C 함수의 매개변수, 그리고 두 조건이 함께 쓰는
변수는 계약을 만드는 Lean 정의의 매개변수로 둔다.
-/

structure Contract (Heap Result : Type) where
  pre : Assertion Heap
  post : Result → Assertion Heap

/-!
함수가 계약을 _만족한다_는 것은 무슨 뜻일까? 호출의 동작은 관계로 나타낸다. `run h r h'`는 힙 `h`에서 시작한 호출이 힙 `h'`에서
결과 `r`을 반환할 수 있다는 뜻이다. 반환하지 않는 호출에는 이런 전이가 없다.
-/

abbrev Returns (H R : Type) := H → R → H → Prop

def CorrectReturn {H R : Type} (run : Returns H R) (contract : Contract H R) : Prop :=
  ∀ h r h', contract.pre h → run h r h' → contract.post r h'

/-!
이것은 _부분 정확성_이다. 사전조건이 성립하고 _호출이 반환하면_ 사후조건이 성립한다. 영원히 반복하는 호출에 대해서는 아무 말도 하지
않는다. 널 포인터를 역참조하는 등 잘못 실행되는 호출에 대해서도 마찬가지다. 이 모델에서는 그런 호출에 전이가 없을 뿐이다. 실행이
안전하다는 증명까지 요구하는 C용 프로그램 논리와 비교하면 이 정의가 보장하는 것은 더 적다. 다음 장들에서 `CorrectReturn`을 읽을 때
이 점을 기억하자.
-/

variable {H : Type} {m : Memory H}

/-!
## 추상 명세 인터페이스

앞에서와 같이 인터페이스는 APD를 매개변수로 받는다. 아래의 정의는 모두 `M : MallocFreeAPD m`을 받는다.

`malloc` 명세에서도 토큰에서 본 타입 문제가 생긴다. ASI가 특정 모듈의 struct나 union 선언에 의존해서는 안 된다. 그래서
`mallocSpec`은 타입이 아니라 객체의 크기를 기준으로 쓴다.

`malloc(n)`은 실패할 수 있다. 그때는 `NULL`을 반환하고 메모리는 주지 않는다. 성공하면 `n`바이트 블록을 가리키는 포인터 `p`를
토큰과 함께 돌려준다. `allocation M n p`는 두 경우를 모두 나타낸다.
-/

def allocation (M : MallocFreeAPD m) (n : Int) (p : Nat) : Assertion H :=
  if p = 0 then m.emp else sep m (M.token n p) (m.memoryBlock n p)

def mallocSpec (M : MallocFreeAPD m) (n : Int) : Contract H Nat where
  pre := fun h => 0 ≤ n ∧ n ≤ m.maxSize ∧ M.memMgr h
  post := fun p => sep m M.memMgr (allocation M n p)

/-!
`memMgr`는 사전조건과 사후조건에 모두 나오지만 가용 목록의 서로 _다른 상태_를 나타낸다. 블록 하나를 꺼냈기 때문이다. 클라이언트가
아는 것은 호출 전에도 후에도 메모리 관리자가 있다는 사실뿐이다.

`free(p)`는 토큰을 포함해 `malloc`이 내준 것을 그대로 소비하고, 메모리 관리자 말고는 아무것도 돌려주지 않는다. 호출이 끝나면
클라이언트는 더 이상 블록을 소유하지 않는다. `NULL`을 해제하는 것은 허용된다.
-/

def freeSpec (M : MallocFreeAPD m) (n : Int) (p : Nat) : Contract H Unit where
  pre := sep m M.memMgr (allocation M n p)
  post := fun _ => M.memMgr

/-!
`exit` 시스템 호출은 원래 malloc/free 라이브러리의 일부가 아니지만, 편의상 그 명세도 여기에 둔다. 사후조건은 `False`다. `exit`를
호출한 뒤에는 아무 일도 일어나지 않으므로, 그 이후에 대해서는 무엇이든 결론 내릴 수 있다.
-/

def exitSpec (m : Memory H) (_code : Int) : Contract H Unit where
  pre := m.emp
  post := fun _ _ => False

/-!
이제 APD를 매개변수로 받는 함수 명세들을 묶어 ASI를 구성할 수 있다.
-/

structure MallocFreeASI (H : Type) where
  malloc : Int → Contract H Nat
  free : Int → Nat → Contract H Unit
  exit : Int → Contract H Unit

def mallocFreeASI (M : MallocFreeAPD m) : MallocFreeASI H :=
  ⟨mallocSpec M, freeSpec M, exitSpec m⟩

/-!
## 타입을 기준으로 한 malloc과 free 명세

`malloc`의 사후조건이 바이트 블록 대신 원하는 타입의 레코드를 기술하면 함수를 사용하는 쪽에서 명세를 다루기가 훨씬 쉽다. 이를 위해
타입을 사용하는 토큰과 계약을 별도로 정의한다.

`Layout`은 이 모델에서 C 타입에 대해 아는 내용이다. 타입의 크기, 그 타입의 객체를 둘 수 있는 주소(`fieldCompatible`), 내용을 정하지
않은 객체가 어떤 주소에 저장되어 있다는 단언(`dataAt`), 그리고 타입 자체에 대한 두 가지 부대조건이 들어 있다. 타입의 정의가
완전하고 적법하다는 조건과, 필요한 정렬을 `malloc`이 보장할 수 있다는 조건이다.
-/

structure Layout (H : Type) where
  size : Int
  fieldCompatible : Nat → Prop
  dataAt : Nat → Assertion H
  legal : Prop
  aligned : Prop

/-!
타입 기반 토큰은 크기 기반 토큰에 주소가 그 타입에 맞는다는 사실을 더한 것이다. APD가 크기 기반 토큰에 대해 제공하는 두 사실은 이
토큰에서도 성립한다.
-/

def mallocToken (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Assertion H :=
  fun h => t.fieldCompatible p ∧ M.token t.size p h

theorem mallocTokenValid (M : MallocFreeAPD m) (t : Layout H) (p : Nat)
    (hn : t.size ≤ 0) : Entails (mallocToken M t p) (m.validPointer p) :=
  fun h ht => M.valid t.size p hn h ht.2

theorem mallocTokenFacts (M : MallocFreeAPD m) (t : Layout H) (p : Nat) (h : H)
    (ht : mallocToken M t p h) : t.fieldCompatible p ∧ m.mallocCompatible t.size p :=
  ⟨ht.1, M.compatible t.size p h ht.2⟩

/-!
타입 기반 계약의 모양은 크기 기반 계약과 같다. 다만 `mallocTyped`는 타입이 적법하고 정렬이 맞아야 한다는 조건을 더 요구한다.
-/

def typedAllocation (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Assertion H :=
  if p = 0 then m.emp else sep m (mallocToken M t p) (t.dataAt p)

def mallocTyped (M : MallocFreeAPD m) (t : Layout H) : Contract H Nat where
  pre := fun h => (mallocSpec M t.size).pre h ∧ t.legal ∧ t.aligned
  post := fun p => sep m M.memMgr (typedAllocation M t p)

def freeTyped (M : MallocFreeAPD m) (t : Layout H) (p : Nat) : Contract H Unit where
  pre := sep m M.memMgr (typedAllocation M t p)
  post := fun _ => M.memMgr

/-!
### 한 계약에서 다른 계약으로

`mallocSpec`과 `mallocTyped`는 같은 `malloc` 함수의 명세다. 따라서 어느 명세로든 클라이언트를 검증할 수 있다. 다만 ASI가 제공하는
명세는 `mallocSpec`이므로, `mallocTyped`를 쓰려면 앞의 계약으로부터 뒤의 계약이 따라온다는 것을 보여야 한다.

`Refines provided requested`가 이 관계를 나타낸다. 사전조건은 더 강해질 수만 있고 사후조건은 더 약해질 수만 있다.
-/

def Refines {R : Type} (provided requested : Contract H R) : Prop :=
  Entails requested.pre provided.pre ∧ ∀ r, Entails (provided.post r) (requested.post r)

/-!
그러면 제공된 계약을 만족하는 함수는 요청한 계약도 만족한다.
-/

theorem CorrectReturn.refine {R : Type} {run : Returns H R} {provided requested : Contract H R}
    (correct : CorrectReturn run provided) (sub : Refines provided requested) :
    CorrectReturn run requested :=
  fun h r h' pre step => sub.2 r h' (correct h r h' (sub.1 h pre) step)

/-!
`sep`으로 만든 단언 사이의 정제를 증명하려면 한쪽은 그대로 두고 다른 쪽만 약화할 수 있어야 한다.
-/

theorem sepMonoRight (P Q R : Assertion H) (sub : Entails Q R) :
    Entails (sep m P Q) (sep m P R) := by
  rintro h ⟨a, b, hab, ha, hb⟩
  exact ⟨a, b, hab, ha, sub b hb⟩

/-!
이제 `malloc`의 정제는 원시 바이트의 할당을 타입이 지정된 저장 영역의 할당으로 바꾸는 문제가 되고, `free`의 정제는 그 반대 방향의
문제가 된다. 이 두 변환이 아래의 전제 `layout`이다.
-/

theorem mallocSpecSub (M : MallocFreeAPD m) (t : Layout H)
    (layout : ∀ p, Entails (allocation M t.size p) (typedAllocation M t p)) :
    Refines (mallocSpec M t.size) (mallocTyped M t) :=
  ⟨fun _ h => h.1, fun p => sepMonoRight _ _ _ (layout p)⟩

theorem freeSpecSub (M : MallocFreeAPD m) (t : Layout H) (p : Nat)
    (layout : Entails (typedAllocation M t p) (allocation M t.size p)) :
    Refines (freeSpec M t.size p) (freeTyped M t p) :=
  ⟨sepMonoRight _ _ _ layout, fun _ _ h => h⟩

/-!
### 메모리 배치 규칙

이 변환은 어디에서 나올까? C가 타입 `t`의 객체를 메모리에 어떻게 배치하는지에 관한 세 가지 기본 규칙에서 나온다.

  - `field`: `malloc`이 `t.size`바이트를 둘 수 있는 주소는 타입 `t`에 맞는다.
  - `bytesToData`: 그런 주소에서는 내용을 정하지 않은 `t.size`바이트를 내용을 정하지 않은 객체로 볼 수 있다.
  - `dataToBytes`: 객체는 언제나 `t.size`바이트로 볼 수 있다.

C의 의미론이 있다면 구체적인 타입에 대해 이 규칙들을 증명할 수 있다. 여기서는 전제 `laws : LayoutLaws m t`로 가정한다.
-/

structure LayoutLaws (m : Memory H) (t : Layout H) : Prop where
  field : ∀ p, m.mallocCompatible t.size p → t.fieldCompatible p
  bytesToData : ∀ p, t.fieldCompatible p → Entails (m.memoryBlock t.size p) (t.dataAt p)
  dataToBytes : ∀ p, Entails (t.dataAt p) (m.memoryBlock t.size p)

/-!
`rawToTyped`의 증명에서 `p = 0`인 경우는 양쪽이 모두 `m.emp`이므로 자명하다. 나머지 경우에는 `M.compatible`에 의해 토큰으로부터 그
주소에 `t.size`바이트를 둘 수 있음을 알고, 따라서 타입 `t`에도 맞는다는 것을 안다. 그러면 바이트를 변환할 수 있다.
-/

theorem rawToTyped (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (p : Nat) :
    Entails (allocation M t.size p) (typedAllocation M t p) := by
  by_cases hp : p = 0
  · simp [allocation, typedAllocation, hp, Entails]
  · intro h hh
    simp only [allocation, hp, ite_false, sep] at hh
    obtain ⟨a, b, hab, token, bytes⟩ := hh
    have field := laws.field p (M.compatible t.size p a token)
    simp only [typedAllocation, hp, ite_false, sep]
    exact ⟨a, b, hab, ⟨field, token⟩, laws.bytesToData p field b bytes⟩

theorem typedToRaw (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (p : Nat) :
    Entails (typedAllocation M t p) (allocation M t.size p) := by
  by_cases hp : p = 0
  · simp [allocation, typedAllocation, hp, Entails]
  · intro h hh
    simp only [typedAllocation, hp, ite_false, sep] at hh
    obtain ⟨a, b, hab, token, data⟩ := hh
    simp only [allocation, hp, ite_false, sep]
    exact ⟨a, b, hab, token.2, laws.dataToBytes p b data⟩

theorem mallocTypedRefinement (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) :
    Refines (mallocSpec M t.size) (mallocTyped M t) :=
  mallocSpecSub M t (rawToTyped M t laws)

theorem freeTypedRefinement (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t)
    (p : Nat) : Refines (freeSpec M t.size p) (freeTyped M t p) :=
  freeSpecSub M t p (typedToRaw M t laws p)

/-!
### 타입 기반 계약 사용하기

타입 기반 계약은 다음과 같이 사용한다. 클라이언트는 원하는 메모리 배치 `t`를 고른다. 예를 들어 자신의 `struct cons`를 고를 수 있다.
가져온 크기 기반 ASI는 `CorrectReturn run (mallocSpec M t.size)` 꼴의 사실을 제공한다. 여기에 정제를 적용하면 자신의 타입에 맞는
사실을 얻는다.
-/

example (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (run : Returns H Nat)
    (malloc : CorrectReturn run (mallocSpec M t.size)) : CorrectReturn run (mallocTyped M t) :=
  malloc.refine (mallocTypedRefinement M t laws)

/-!
`free`도 같은 방식으로 처리한다. 라이브러리는 타입을 전혀 보지 않는다. 라이브러리의 명세는 모든 크기에 대해 한 번만 증명하거나
가정하면 된다.
-/

example (M : MallocFreeAPD m) (t : Layout H) (laws : LayoutLaws m t) (p : Nat)
    (run : Returns H Unit) (free : CorrectReturn run (freeSpec M t.size p)) :
    CorrectReturn run (freeTyped M t p) :=
  free.refine (freeTypedRefinement M t laws p)

/-!
`ch14_VSU_stack`에서 이 방식을 다시 보게 된다. 거기서 `newstack`은 `struct stack`을, `push`는 `struct cons`를 할당한다.

## 다음 장: `ch14_VSU_stack`
-/

end VC.Spec_stdlib
