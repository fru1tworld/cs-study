/-!
# Verifiable C에서 연결 리스트 다루기

이 장에서는 배열에서 포인터 구조로 넘어가 연결 리스트의 표현 술어, 분리, 프레임을 다룬다. `ch01_Verif_sumarray`에서처럼 C 프로그램과
명세는 말과 수학적 표기로 설명하고, 정리는 C 코드가 아니라 프로그램의 Lean 모델을 대상으로 한다. 이 장에는 연습문제가 없다.

## C 프로그램

짧은 C 프로그램 `reverse.c`를 보자.

```c
#include <stddef.h>

struct list {unsigned head; struct list *tail;};

struct list *reverse (struct list *p) {
  struct list *w, *t, *v;
  w = NULL;
  v = p;
  while (v) {
    t = v->tail;
    v->tail = w;
    w = v;
    v = t;
  }
  return w;
}
```

이 프로그램은 `head` 값들은 그대로 두고 `tail` 포인터를 모두 갱신해 연결 리스트 `p`의 순서를 뒤집는다. 실행 중 어느 시점에서든 `w`는
이미 뒤집은 부분을, `v`는 아직 처리하지 않은 부분을 가리킨다. 원소가 1, 2, 3인 리스트에서 두 변수는 다음 상태를 차례로 지난다.

```
w: NULL                      v: 1 -> 2 -> 3 -> NULL
w: 1 -> NULL                 v: 2 -> 3 -> NULL
w: 2 -> 1 -> NULL            v: 3 -> NULL
w: 3 -> 2 -> 1 -> NULL       v: NULL
```
-/

namespace VC.Verif_reverse

/-!
## 명세

### 연결 리스트의 귀납적 정의

연결 리스트의 표현 술어는 다음과 같이 정의한다.

```
listrep []        p  =  (p = NULL) ∧ emp
listrep (h :: hs) p  =  ∃ y, p ↦ (h, y) * listrep hs y
```

메모리 주소 `p`에 수학적 수열 `sigma`를 표현하는 연결 리스트가 있다는 사실을 _표현 술어_ `listrep sigma p`로 나타내자. 분리 논리에서는
`sigma`에 대한 재귀로 정의한다. `p ↦ (h, y)`는 “주소 `p`에 머리가 `h`이고 꼬리가 `y`인 리스트 셀이 있다”, `emp`는 “메모리가 비어 있다”는
뜻이다. `*`는 _분리 논리곱_으로, 메모리가 서로 겹치지 않는 두 부분으로 나뉘고 각 부분이 양쪽 단언을 하나씩 만족한다는 뜻이다. 정의는
위와 같다.

`sigma`의 머리가 `h`이고 꼬리가 `hs`이면 주소 `p`에 `(h, y)`를 담은 cons 셀이 있다. 셀과 분리된 주소 `y`에는 나머지 리스트의 표현이
있다. 따라서 `listrep (h :: hs) p`가 차지하는 메모리 영역에는 주소 `p`의 첫 cons 셀과 주소 `y`에서 시작하는 나머지 cons 셀이 들어간다.
반대로 `sigma`가 `[]`이면 `p`는 널 포인터이고 차지하는 메모리 영역은 비어 있다.

`p = NULL`은 순수 명제다. 빈 영역이든 아니든 메모리 영역을 전혀 지정하지 않으므로 분리할 대상이 없다. 그래서 `emp`와 결합할 때 `*`이
아니라 일반 논리곱을 쓴다.

### Lean 모델의 힙

Lean에서 `listrep`을 정의하려면 메모리의 한 조각이 무엇인지 정해야 한다. 여기서는 연결 리스트가 소유한 셀들을 순회 순서로 나열한
리스트로 표현한다. 셀에는 주소와 값, 다음 셀의 주소가 있다. 값의 타입은 아무 `α`나 될 수 있고, C 프로그램에서는 `unsigned`다.
-/

/--
소유한 노드를 순회 순서로 나열한다. 주소 0은 널 포인터를 나타낸다. -/
structure Node (α : Type) where
  address : Nat
  value : α
  next : Nat

abbrev Heap (α : Type) := List (Node α)

/-!
술어 `listrep xs p h`는 `h`가 `p`에서 시작하고 `xs`를 표현하는 연결 리스트의 메모리와 _정확히_ 일치한다는 뜻이다. 분리 논리곱을 대신해 네
번째 항이 주소 `p`가 나머지 셀 가운데 나오지 않는다고 말한다.
-/

def listrep {α : Type} : List α → Nat → Heap α → Prop
  | [], p, h => p = 0 ∧ h = []
  | _ :: _, _, [] => False
  | x :: xs, p, n :: ns =>
    p ≠ 0 ∧ n.address = p ∧ n.value = x ∧
    p ∉ ns.map Node.address ∧ listrep xs n.next ns

theorem listrep_null (p : Nat) (h : Heap α) : listrep [] p h ↔ p = 0 ∧ h = [] := Iff.rfl

/-!
이 모델은 C를 여러 면에서 단순화한다. 주소는 셀 하나를 통째로 가리키는 자연수이므로 셀의 두 필드에는 따로 주소가 없다. 접근 권한이 없고,
할당과 타입도 고려하지 않는다.

### 분리 논리곱

`listrep (h :: hs) p`의 등식을 분리 논리의 모습 그대로 되살릴 수 있다. `p ↦ (v, next)`에 해당하는 `dataAtNode`는 셀 하나를 기술한다.
-/

def dataAtNode (v : α) (next p : Nat) (h : Heap α) : Prop :=
  p ≠ 0 ∧ h = [⟨p,v,next⟩]

/-!
`P`와 `Q`의 분리 논리곱은 공통된 주소가 없는 두 부분으로 이루어진 힙에서 첫 부분이 `P`를, 둘째 부분이 `Q`를 만족할 때 성립한다. (이
모델의 힙은 순회 순서로 나열한 리스트이므로 여기서는 두 부분의 순서도 중요하다. 실제 분리 논리에서는 순서가 중요하지 않아 `P * Q`와
`Q * P`의 뜻이 같다.)
-/

def sepConj (P Q : Heap α → Prop) (h : Heap α) : Prop :=
  ∃ left right, h = left ++ right ∧
    (∀ a ∈ left.map Node.address, a ∉ right.map Node.address) ∧ P left ∧ Q right

theorem listrep_cons_iff (x : α) (xs : List α) (p : Nat) (h : Heap α) :
    listrep (x :: xs) p h ↔ ∃ y, sepConj (dataAtNode x y p) (listrep xs y) h := by
  constructor
  · intro rep
    cases h with
    | nil => exact False.elim rep
    | cons n ns =>
      obtain ⟨hp, rfl, rfl, fresh, tailRep⟩ := rep
      exact ⟨n.next, [n], ns, rfl, by simpa using fresh, ⟨hp, rfl⟩, tailRep⟩
  · rintro ⟨y, left, right, rfl, apart, ⟨hp, rfl⟩, tailRep⟩
    exact ⟨hp, rfl, rfl, apart p (by simp), tailRep⟩

/-!
### 지역 사실

표현 술어를 새로 정의할 때는 거기서 어떤 _순수_ 명제가 따라오는지 증명해 두면 편리하다. 가장 간단한 예는 셀 하나다. `p`에 셀이 있으면
`p`는 널 포인터가 아니다.
-/

theorem data_at_isptr_example1 (v : α) (next p : Nat) (h : Heap α)
    (cell : dataAtNode v next p h) : p ≠ 0 := cell.1

/-!
이런 보조정리를 그 술어의 _지역 사실_이라고 한다. 술어마다 하나씩 두고, 술어에서 끌어낼 수 있는 순수 명제를 모두 모은다. 증명하다 보면
오른쪽이 순수 명제인 함의를 자주 만나기 때문이다. 이런 함의는 왼쪽의 공간 단언에서 순수한 사실을 모두 꺼낸 다음 메모리는 잊어버리는
방식으로 증명한다. 꺼낸 사실이 충분히 강할 때만 통하는 방법이다. 너무 일찍 잊으면 증명할 수 있던 목표가 증명할 수 없는 목표로 바뀐다.

`listrep`의 지역 사실은 `p`가 널인 것과 수열이 비어 있는 것이 동치라는 것이다. (C에서는 `p`가 포인터이거나 널이고, 가령 초기화되지 않은
값은 아니라는 사실도 함께 적는다. 우리 모델에서는 모든 주소가 자연수이므로 따질 필요가 없다.)

수열에 대해 경우를 나누어 증명한다. 비어 있으면 양쪽이 모두 성립한다. 비어 있지 않으면 `listrep`에 따라 `p`는 널이 아니고, `a :: as`
꼴의 리스트는 결코 `[]`이 아니므로 양쪽이 모두 거짓이다.
-/

theorem listrep_local_facts (xs : List α) (p : Nat) (h : Heap α) (hr : listrep xs p h) :
    p = 0 ↔ xs = [] := by
  cases xs with
  | nil => exact ⟨fun _ => rfl, fun _ => hr.1⟩
  | cons a as =>
    cases h with
    | nil => exact False.elim hr
    | cons n ns => simp [hr.1]

/-!
### 유효한 포인터

C에서 `p != NULL`이나 `p == q`처럼 포인터를 비교하려면 `p`가 _유효한 포인터_여야 한다. 즉, 널이거나 실제로 할당된 객체 안을 가리켜야
한다. 모델에서 유효한 포인터는 널이거나 소유한 셀의 주소다.
-/

/-- null 포인터는 유효하다. 나머지 포인터는 소유한 노드의 주소여야 한다. -/
def validPointer (p : Nat) (h : Heap α) : Prop := p = 0 ∨ p ∈ h.map Node.address

/-!
`p`에 리스트 셀이 있다는 것을 알면 `p`가 유효하다는 것을 증명할 수 있다.
-/

theorem struct_list_valid_pointer_example (v : α) (next p : Nat) (h : Heap α)
    (cell : dataAtNode v next p h) : validPointer p h := by
  rcases cell with ⟨_,rfl⟩
  exact Or.inr (by simp)

/-!
우리가 정의한 술어에 대해서도 같은 사실이 성립해야 한다. 연결 리스트의 첫 포인터는 유효하다. 수열에 대해 경우를 나누면 증명할 수 있고
귀납법은 필요하지도 않다. 비어 있으면 포인터는 널이고, 그렇지 않으면 첫 셀이 `p`에 있다.
-/

theorem listrep_valid_pointer (xs : List α) (p : Nat) (h : Heap α) (hr : listrep xs p h) :
    validPointer p h := by
  cases xs with
  | nil => exact Or.inl hr.1
  | cons a as =>
    cases h with
    | nil => exact False.elim hr
    | cons n ns => exact Or.inr (by simp [hr.2.1])

/-!
### `reverse`의 명세

`reverse`의 명세도 `sumarray`의 명세처럼 세 부분으로 이루어진다.

  - _WITH_: 사전조건과 사후조건 양쪽에서 참조할 수 있는 수열 `sigma`와 주소 `p`.
  - _사전조건_: `struct list`에 대한 포인터 타입인 함수 매개변수에는 `p`가 들어 있다. 메모리의 주소 `p`에는 `sigma`를 표현하는 연결 리스트가
    있다. 즉, `listrep sigma p`가 성립한다.
  - _사후조건_: 다음을 만족하는 주소 `q`가 존재한다. 함수는 `q`를 반환하고, 메모리의 주소 `q`에는 `sigma`를 뒤집은 수열을 표현하는 연결
    리스트가 있다. 즉, `listrep sigma.reverse q`가 성립한다.

사전조건은 리스트가 차지하는 메모리만 이야기한다. 나머지 메모리는 어떻게 될까? 분리 논리에서는 적을 필요가 없다. 함수는 사전조건에 기술된
메모리만 건드릴 수 있으므로 그 밖의 모든 것, 곧 _프레임_은 바뀌지 않는다. 이 이야기는 장 끝에서 다시 한다.

## Lean 모델

함수 `reverseNodes`는 반복문의 두 변수를 인수로 받는다. 이미 뒤집은 부분은 주소 `doneHead`(변수 `w`)와 그 셀들 `doneHeap`으로 주어지고,
마지막 인수는 아직 처리하지 않은 셀들이다. 재귀 호출 한 번이 루프 본문을 한 번 실행한 것이다. 남은 셀 가운데 첫 셀의 `tail`이 `w`로
바뀌고, 그 셀이 이미 뒤집은 부분의 맨 앞으로 옮겨지며, 그 셀의 주소가 새로운 `w`가 된다.
-/

def reverseNodes (doneHead : Nat) (doneHeap : Heap α) : Heap α → Nat × Heap α
  | [] => (doneHead, doneHeap)
  | n :: tail => reverseNodes n.address ({ n with next := doneHead } :: doneHeap) tail

/-!
주소 100과 104에 셀이 있는 리스트 `'a', 'b'`를 뒤집어 보자. 셀의 주소와 값은 그대로이고 포인터만 바뀐다.
-/

#eval
  let result := reverseNodes 0 [] [⟨100, 'a', 104⟩, ⟨104, 'b', 0⟩]
  (result.1, result.2.map fun n => (n.address, n.value, n.next))
-- ==> (104, [(104, 'b', 100), (100, 'a', 0)])

theorem reverse_values (source doneHeap : Heap α) (doneHead : Nat) :
    ((reverseNodes doneHead doneHeap source).2.map Node.value) =
      (source.map Node.value).reverse ++ doneHeap.map Node.value := by
  induction source generalizing doneHead doneHeap with
  | nil => simp [reverseNodes]
  | cons n ns ih => simp [reverseNodes, ih, List.append_assoc]

/-!
주소도 같은 방식으로 뒤집힌다. 그러므로 이 함수는 셀을 할당하지도 해제하지도 않는다. 결과가 차지하는 메모리는 이전과 같은 주소들로
이루어진다.
-/

theorem reverse_addresses (source doneHeap : Heap α) (doneHead : Nat) :
    (reverseNodes doneHead doneHeap source).2.map Node.address =
      (source.map Node.address).reverse ++ doneHeap.map Node.address := by
  induction source generalizing doneHead doneHeap with
  | nil => simp [reverseNodes]
  | cons n ns ih => simp [reverseNodes, ih, List.append_assoc]

/-!
## 모델의 정확성

### 루프 불변식

`w = NULL;`과 `v = p;`의 기호 실행은 간단하다. 실행하고 나면 `w`에는 널이, `v`에는 `p`가 들어 있다. 다음 명령은 `while` 루프이므로 루프
불변식을 제시해야 한다. 장 첫머리의 그림에서 실마리를 얻을 수 있다. 원래 수열은 이미 뒤집은 부분 `s1`과 아직 처리하지 않은 부분 `s2`로
이루어진다.

> 다음을 만족하는 수열 `s1`, `s2`와 주소 `w`, `v`가 존재한다. `sigma = s1.reverse ++ s2`이고, 변수 `w`와 `v`에는 이 주소들이 들어 있으며,
> 메모리는 `listrep s1 w * listrep s2 v`로 기술된다.

`ch01_Verif_sumarray`에서처럼 루프에 대해 증명할 것은 네 가지다.

**1. 사전조건에서 불변식이 따라온다.** 이 함의의 왼쪽은 루프가 시작될 때 아는 사실이고 오른쪽에는 존재 양화사가 네 개 있다. 각각의 값을
고르는 것이 좋은 방법이다. `s1`은 `[]`, `s2`는 `sigma`, `w`는 널, `v`는 `p`로 정한다. 남는 것은 빈 메모리가 빈 리스트를 표현한다는
사실이며 이는 `listrep`의 정의다.
-/

example : listrep ([] : List α) 0 [] := ⟨rfl, rfl⟩

/-!
**2. 루프 조건을 평가할 수 있다.** 예를 들어 `while (a[i]>0) ...`에서 `i`가 배열 범위를 벗어날 수 있다고 하자. 그러면 버퍼 범위 밖 접근이
일어나는데, 이는 C에서 정의되지 않은 동작이므로 그런 일이 없음을 증명해야 한다. 우리 루프의 조건은 포인터 `v`를 널과 비교한다. 그러려면
`v`가 유효한 포인터여야 하며, 이는 `listrep_valid_pointer`에 따라 `listrep s2 v`에서 얻는다.

**3. 루프 본문이 불변식을 보존한다.** 호어 논리에서는 삼중항 `{Inv ∧ Test} body {Inv}`로 쓴다. 여기서 조건은 `v`이고, `v`가 널이 아니라는
뜻이다. 첫 명령 `t = v->tail;`은 주소 `v`의 셀을 읽는데 불변식에는 그런 셀이 보이지 않는다. `listrep s2 v` 안에 숨어 있기 때문이다. 이를
드러내려면 `s2`에 대해 경우를 나눈다.

  - `s2 = []`이면 `v`가 널이므로 루프 조건과 모순된다.
  - `s2 = h :: r`이면 `v ↦ (h, y) * listrep r y`인 주소 `y`가 있다. 이제 셀이 보이므로 네 대입문을 순방향으로 지날 수 있다.

메모리에 관한 단언은 다음과 같이 바뀐다. 메모리에 영향을 주는 것은 저장 명령 `v->tail = w;`뿐이고 나머지 세 명령은 변수에 대입한다.

```
                  listrep s1 w * v ↦ (h, y) * listrep r y
t = v->tail;      listrep s1 w * v ↦ (h, y) * listrep r y        (t contains y)
v->tail = w;      listrep s1 w * v ↦ (h, w) * listrep r y
w = v;
v = t;
```

루프 본문의 끝에서는 존재 양화사의 값을 다시 골라 불변식을 되살려야 한다. 이번에는 `h :: s1`, `r`, `v`의 이전 값, `y`다. `listrep`의
정의에 따라 마지막 단언의 앞 두 부분을 합치면 `listrep (h :: s1) v`가 된다. 순수 명제 부분은 `sigma = s1.reverse ++ h :: r`에서 얻는다.
`(h :: s1).reverse ++ r = (s1.reverse ++ [h]) ++ r`이기 때문이다.

아래 정리는 Lean 모델에서 이 단계를 나타낸다. 가정 `apart`가 두 리스트 사이의 분리 논리곱 역할을 한다.
-/

/-- 루프 본문에서 v의 첫 노드를 w 앞으로 옮겨도 나머지를 포함한 원래 값 목록은 보존된다. -/
theorem body_reverse_step (sigma s1 : List α) (v : α) (rest : List α) (w p : Nat)
    (doneHeap : Heap α) (node : Node α) (tailHeap : Heap α)
    (inv : sigma = s1.reverse ++ v :: rest)
    (doneRep : listrep s1 w doneHeap) (pending : listrep (v :: rest) p (node :: tailHeap))
    (apart : ∀ addr ∈ (node :: tailHeap).map Node.address, addr ∉ doneHeap.map Node.address) :
    sigma = (v :: s1).reverse ++ rest ∧
    listrep (v :: s1) p ({node with next := w} :: doneHeap) ∧
    listrep rest node.next tailHeap := by
  rcases pending with ⟨hp, ha, hv, _, tailRep⟩
  exact ⟨by simpa [List.append_assoc] using inv,
    ⟨hp, ha, hv, apart p (by simp [ha]), doneRep⟩, tailRep⟩

/-!
**4. 루프를 나올 때 불변식이 결과를 준다.** 루프가 끝나면 불변식과 조건의 부정을 안다. 따라서 `v`는 널이다. `listrep`의 지역 사실에
따라 `s2 = []`이다. 그러면 `sigma = s1.reverse`이고 `sigma.reverse = s1`이므로, `listrep s1 w`는 사후조건이 반환된 포인터 `w`에 요구하는
바로 그 단언이다.
-/

example (sigma s1 s2 : List α) (w v : Nat) (doneHeap pending : Heap α)
    (inv : sigma = s1.reverse ++ s2)
    (doneRep : listrep s1 w doneHeap) (pendingRep : listrep s2 v pending) (stop : v = 0) :
    listrep sigma.reverse w doneHeap := by
  have empty : s2 = [] := (listrep_local_facts s2 v pending pendingRep).mp stop
  simpa [inv, empty] using doneRep

/-!
### 루프 전체

재귀 함수에 대해서는 임의의 상태에서 루프를 실행한 결과를 아직 처리하지 않은 수열에 대한 귀납법으로 증명한다. 그 수열이 `xs`이고 이미
뒤집은 부분이 `ys`를 표현하면 결과는 `xs.reverse ++ ys`를 표현한다. 귀납 단계에서는 셀 하나가 한쪽에서 다른 쪽으로 옮겨진 뒤에도 두
부분이 분리되어 있음을 함께 보여야 한다.
-/

theorem reverse_spec (xs ys : List α) (p q : Nat) (source doneHeap : Heap α)
    (hs : listrep xs p source) (hd : listrep ys q doneHeap)
    (apart : ∀ a ∈ source.map Node.address, a ∉ doneHeap.map Node.address) :
    let result := reverseNodes q doneHeap source
    listrep (xs.reverse ++ ys) result.1 result.2 := by
  induction xs generalizing p q source doneHeap ys with
  | nil =>
    rcases hs with ⟨rfl, rfl⟩
    simpa [reverseNodes] using hd
  | cons x xs ih =>
    cases source with
    | nil => exact False.elim hs
    | cons n ns =>
      rcases hs with ⟨hp, addr, valEq, fresh, tailRep⟩
      let changed := { n with next := q }
      have newRep : listrep (x :: ys) n.address (changed :: doneHeap) :=
        ⟨by simpa [addr] using hp, rfl, valEq, apart n.address (by simp), hd⟩
      have separated : ∀ a ∈ ns.map Node.address, a ∉ (changed :: doneHeap).map Node.address := by
        intro a hm
        simp only [List.map_cons, List.mem_cons, not_or]
        constructor
        · intro eq
          apply fresh
          simpa [eq, changed, addr] using hm
        · exact apart a (List.mem_cons_of_mem _ hm)
      simpa [reverseNodes, changed, List.append_assoc] using
        ih (x :: ys) n.next n.address ns (changed :: doneHeap) tailRep newRep separated

/-!
뒤집은 부분이 빈 상태에서 시작하면 함수의 명세를 얻는다.
-/

theorem body_reverse (xs : List α) (p : Nat) (h : Heap α) (rep : listrep xs p h) :
    let result := reverseNodes 0 [] h
    listrep xs.reverse result.1 result.2 := by
  simpa using reverse_spec xs [] p 0 h [] rep ⟨rfl,rfl⟩ (by simp)

/-!
## 왜 분리 논리가 필요할까?

지금까지의 논증을 돌아보면 굳이 분리가 필요했는지 분명하지 않을 수 있다. 자세히 살펴보자.

### 리스트 안의 주소는 서로 다르다

길이가 2 이상인 연결 리스트가 차지하는 메모리는 다음과 같은 형태다.

```
x ↦ (a, y) * y ↦ (b, z) * listrep l z
```

우선 `listrep`의 정의 자체에 ‘분리’가 들어 있다. 첫 셀이 나머지 리스트와 분리되어 있는 것이다. 이 덕분에 한 연결 리스트에서 같은 주소를 두
번 사용할 수 없다. 예를 들어 길이가 2 이상인 연결 리스트 `listrep (a :: b :: l) x`를 보자. 위의 조건을 만족하는 두 주소 `y`와 `z`가 있어야
한다. 분리 논리곱은 `x`와 `y`가 서로 달라야 함을 알려 준다. 이를 형식화하면 다음 보조정리들을 증명할 수 있다. 첫 번째는 두 셀을
드러낸다.
-/

theorem listrep_len_ge2_fact (a b : α) (xs : List α) (x : Nat) (h : Heap α)
    (hr : listrep (a :: b :: xs) x h) :
    ∃ y z ns, h = ⟨x,a,y⟩ :: ⟨y,b,z⟩ :: ns ∧ listrep xs z ns := by
  cases h with
  | nil => exact False.elim hr
  | cons first ns =>
    rcases hr with ⟨_, ha, va, _, hr⟩
    cases ns with
    | nil => exact False.elim hr
    | cons second ns =>
      rcases hr with ⟨_, hb, vb, _, tailRep⟩
      refine ⟨first.next, second.next, ns, ?_, tailRep⟩
      cases first
      cases second
      simp_all

/-!
주소가 서로 다른 이유는 분리된 두 셀이 같은 주소에 있을 수 없기 때문이다.
-/

theorem data_at_conflict (a b : α) (y z p : Nat) (h : Heap α) :
    ¬ sepConj (dataAtNode a y p) (dataAtNode b z p) h := by
  rintro ⟨left, right, _, apart, ⟨_, rfl⟩, ⟨_, rfl⟩⟩
  exact apart p (by simp) (by simp)

theorem listrep_len_ge2_address_different (a b : α) (xs : List α) (x y z : Nat) (tailHeap : Heap α)
    (hr : listrep (a :: b :: xs) x (⟨x,a,y⟩ :: ⟨y,b,z⟩ :: tailHeap)) : x ≠ y := by
  intro eq
  exact hr.2.2.2.1 (by simp [eq])

/-!
C에서는 `x ≠ y`만으로도 충분하지 않다. `x`의 셀이 `y`의 셀의 _어떤 필드와도_ 겹치지 않는다는 것을 알아야 한다. 예를 들어
`x != &(y->tail)`이고 `&(x->tail) != y`여야 한다. 그렇지 않으면 `y->tail`에 값을 저장할 때 `x->head`가 바뀌지 않는다고 보장할 수 없다. VST의
분리 논리곱은 이 점도 포함한다. 우리 모델의 주소는 셀 전체를 가리키므로 이를 표현할 수 없다.

분리 논리 없이도 주소가 서로 겹치지 않는다는 절을 추가해 `listrep`을 정의할 수 있다. 예를 들어 주소 `x`에 수열 `a, b, c`가 있다면, 어떤
`y`와 `z`가 있어서 `x`에 `(a, y)`, `y`에 `(b, z)`, `z`에 `(c, NULL)`이 저장되어 있고 `x`, `y`, `z`가 모두 다르다고 적으면 된다. 일반적으로
이런 단언의 길이는 리스트 길이의 제곱에 비례한다. 게다가 필드끼리도 겹치지 않는다고 보장하려면 단언을 더 추가해야 한다.

### 저장은 한 부분만 바꾼다

저장 명령의 앞뒤 단언은 다음과 같다.

```
                  listrep s1 w * v ↦ (h, y) * listrep r y
v->tail = w;      listrep s1 w * v ↦ (h, w) * listrep r y
```

루프 본문에 관한 추론에서도 분리 논리곱의 각 부분이 서로 겹치지 않는 메모리 조각을 나타낸다는 사실을 암묵적으로 사용했다. 저장 명령을
다시 보자. `v ↦ (h, y)`가 `v ↦ (h, w)`로 바뀌는 것은 자연스럽다. 그런데 `listrep s1 w` 같은 다른 부분은 왜 영향을 받지 않을까? 각 부분이
분리되어 있기 때문이다. 이 분리 덕분에 `listrep s1 w`가 나타내는 연결 리스트에서는 주소 `v`를 쓰지 않는다고 보장할 수 있다.

`reverseNodes`에서는 이 점이 드러나지 않는다. 셀을 하나씩 건네받을 뿐 다른 것을 건드릴 방법이 없기 때문이다. 분리가 하는 일을 보려면
모두가 공유하는 메모리 하나를 가진 모델이 필요하다. `Store`는 주소마다 셀을 대응시키고 셀이 없으면 `none`을 준다. `write`는 한 주소의 셀을
바꾼다.
-/

abbrev Store (α : Type) := Nat → Option (α × Nat)

def Store.write (m : Store α) (p : Nat) (cell : α × Nat) : Store α :=
  fun q => if q = p then some cell else m q

/-!
이제 C 반복문을 실제 포인터와 함께 한 줄씩 따라갈 수 있다. 첫 번째 인수는 Lean이 재귀를 받아들이도록 반복 횟수를 제한한다. 순환하는
리스트에서는 루프가 끝나지 않을 수도 있기 때문이다. 제한이 너무 작거나 셀이 없는 주소를 읽으면 결과는 `none`이다.
-/

def reverseLoop : Nat → Store α → Nat → Nat → Option (Nat × Store α)
  | fuel, m, w, v =>
    if v = 0 then some (w, m)                                   -- while (v)
    else match fuel with
      | 0 => none
      | fuel + 1 => do
        let (head, t) ← m v                                     -- t = v->tail;
        reverseLoop fuel (m.write v (head, w)) v t              -- v->tail = w; w = v; v = t;

/-!
힙의 모든 셀이 저장소에 있으면 저장소가 그 힙을 _담고 있다_고 하자. 힙에 없는 주소에 쓰는 것은 이 사실을 깨뜨리지 않는다. 앞의 질문에 대한
답이 이 보조정리 하나에 담겨 있다.
-/

def Holds (m : Store α) (h : Heap α) : Prop :=
  ∀ n ∈ h, m n.address = some (n.value, n.next)

theorem holds_write (m : Store α) (h : Heap α) (p : Nat) (cell : α × Nat)
    (separate : p ∉ h.map Node.address) (hm : Holds m h) : Holds (m.write p cell) h := by
  intro n hn
  have hne : n.address ≠ p := by
    intro eq
    exact separate (eq ▸ List.mem_map_of_mem hn)
  simpa [Store.write, hne] using hm n hn

/-!
이를 이용해 두 모델을 연결할 수 있다. 저장소가 이미 뒤집은 부분과 아직 처리하지 않은 부분을 담고 있고 두 부분이 분리되어 있으면, 포인터를
따라가는 루프는 `reverseNodes`와 같은 결과를 계산한다. 결론의 마지막 부분은 프레임에 관한 것이다. 뒤집는 리스트 바깥의 모든 주소는 원래대로
남는다.
-/

theorem reverseLoop_spec (xs : List α) (m : Store α) (w v : Nat) (doneHeap source : Heap α)
    (rep : listrep xs v source) (hs : Holds m source) (hd : Holds m doneHeap)
    (apart : ∀ a ∈ source.map Node.address, a ∉ doneHeap.map Node.address) :
    ∃ m', reverseLoop xs.length m w v = some ((reverseNodes w doneHeap source).1, m') ∧
      Holds m' (reverseNodes w doneHeap source).2 ∧
      ∀ a, a ∉ source.map Node.address → m' a = m a := by
  induction xs generalizing m w v doneHeap source with
  | nil =>
    obtain ⟨rfl, rfl⟩ := rep
    exact ⟨m, by simp [reverseLoop, reverseNodes], hd, fun _ _ => rfl⟩
  | cons x xs ih =>
    cases source with
    | nil => exact False.elim rep
    | cons n ns =>
      obtain ⟨hv, rfl, rfl, fresh, tailRep⟩ := rep
      have read : m n.address = some (n.value, n.next) := hs n (by simp)
      -- 아직 처리하지 않은 셀들은 저장의 영향을 받지 않는다.
      have hs' : Holds (m.write n.address (n.value, w)) ns :=
        holds_write m ns _ _ fresh fun k hk => hs k (List.mem_cons_of_mem _ hk)
      -- 이미 뒤집은 셀들도 마찬가지이고, 바뀐 셀이 여기에 더해진다.
      have hd' : Holds (m.write n.address (n.value, w)) ({ n with next := w } :: doneHeap) := by
        intro k hk
        rcases List.mem_cons.mp hk with rfl | hk
        · simp [Store.write]
        · exact holds_write m doneHeap _ _ (apart n.address (by simp)) hd k hk
      have apart' : ∀ a ∈ ns.map Node.address,
          a ∉ ({ n with next := w } :: doneHeap).map Node.address := by
        intro a ha
        simp only [List.map_cons, List.mem_cons, not_or]
        exact ⟨fun eq => fresh (eq ▸ ha), apart a (List.mem_cons_of_mem _ ha)⟩
      obtain ⟨m', run, result, frame⟩ :=
        ih (m.write n.address (n.value, w)) n.address n.next _ ns tailRep hs' hd' apart'
      refine ⟨m', ?_, result, ?_⟩
      · simpa [reverseLoop, hv, read, reverseNodes] using run
      · intro a ha
        simp only [List.map_cons, List.mem_cons, not_or] at ha
        rw [frame a ha.2]
        simp [Store.write, ha.1]

/-!
### 프레임

`w = NULL`로 루프를 시작하면 포인터 모델에 대한 `reverse`의 명세를 얻는다. 여기에 메모리의 다른 리스트를 덧붙여 말할 수 있다. 다른 리스트가
뒤집는 리스트와 분리되어 있기만 하면 실행한 뒤에도 같은 내용으로 그대로 남아 있다. 분리 논리에서는 _프레임 규칙_이라는 일반 원리에서 이런
확장을 공짜로 얻는다. `{P} c {Q}`에서 `{P * R} c {Q * R}`를 이끌어 낼 수 있다는 규칙이다. (단, `R`에 `c`가 대입하는 변수가 나오지 않아야
한다.)
-/

theorem reverseLoop_frame (xs ys : List α) (m : Store α) (p r : Nat) (h other : Heap α)
    (rep : listrep xs p h) (hm : Holds m h)
    (otherRep : listrep ys r other) (otherHeld : Holds m other)
    (apart : ∀ a ∈ other.map Node.address, a ∉ h.map Node.address) :
    ∃ q m' h', reverseLoop xs.length m 0 p = some (q, m') ∧
      listrep xs.reverse q h' ∧ Holds m' h' ∧
      listrep ys r other ∧ Holds m' other := by
  obtain ⟨m', run, result, frame⟩ :=
    reverseLoop_spec xs m 0 p [] h rep hm (by intro n hn; cases hn) (by simp)
  refine ⟨_, m', _, run, body_reverse xs p h rep, result, otherRep, fun n hn => ?_⟩
  rw [frame n.address (apart _ (List.mem_map_of_mem hn))]
  exact otherHeld n hn

/-!
리스트들이 분리되어 있지 _않으면_ 어떻게 될까? 다음 저장소에는 셀이 세 개 있다. 한 리스트는 주소 1에서 시작하고 `'a', 'b'`를 담고 있다. 다른
리스트는 주소 3에서 시작하고 `'c', 'b'`를 담고 있다. 두 리스트는 주소 2의 셀을 공유한다.
-/

def sharedStore : Store Char
  | 1 => some ('a', 2)
  | 2 => some ('b', 0)
  | 3 => some ('c', 2)
  | _ => none

/-- `p`에서 시작해 최대 `fuel`개의 셀을 따라간다. -/
def readList : Nat → Store α → Nat → Option (List α)
  | fuel, m, p =>
    if p = 0 then some []
    else match fuel with
      | 0 => none
      | fuel + 1 => do
        let (head, next) ← m p
        return head :: (← readList fuel m next)

#eval readList 10 sharedStore 1
-- ==> some ['a', 'b']
#eval readList 10 sharedStore 3
-- ==> some ['c', 'b']

/-!
첫 번째 리스트는 제대로 뒤집힌다. 그런데 함수에 넘기지도 않은 두 번째 리스트가 바뀌었다.
-/

#eval do
  let (q, m) ← reverseLoop 2 sharedStore 0 1
  readList 10 m q
-- ==> some ['b', 'a']

#eval do
  let (_, m) ← reverseLoop 2 sharedStore 0 1
  readList 10 m 3
-- ==> some ['c', 'b', 'a']

/-!
C 프로그램이 포인터 자료구조나 배열의 일부분을 조작할 때, 주소들이 서로 겹치지 않는다는 사실은 정확성 증명에 중요하다. 분리 논리는 이런
구조의 갱신을 추론하는 데 필수적이다. 분리 논리의 단언은 별도의 절을 덧붙이지 않아도 모든 부분이 서로 분리되어 있음을 말해 준다.
-/

end VC.Verif_reverse
