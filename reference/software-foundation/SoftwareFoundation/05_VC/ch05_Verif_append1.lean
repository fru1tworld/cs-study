import SoftwareFoundation.«05_VC».ch02_Verif_reverse

/-!
# 리스트 구간

원래 장은 C 함수 하나를 VST로 검증한다. 이 판에서는 함수의 명세를 서술하고, 완전한 연결 리스트와 리스트
구간의 표현 술어를 Lean으로 정의한 다음, 함수를 본뜬 Lean 모델의 성질을 증명한다. C 프로그램 자체를
검증하는 것은 아니다.
-/

/-!
## C 프로그램

짧은 C 프로그램 `append.c`를 살펴보자.

```c
#include <stddef.h>

struct list {int head; struct list *tail;};

struct list *append (struct list *x, struct list *y) {
  struct list *t, *u;
  if (x==NULL)
    return y;
  else {
    t = x;
    u = t->tail;
    while (u!=NULL) {
      t = u;
      u = t->tail;
    }
    t->tail = y;
    return x;
  }
}
```

이 장에서는 기존 노드를 그대로 사용해 두 연결 리스트를 이어 붙이는 연산을 추론하는 방법을 배운다.
프로그램이 끝나면 원래의 두 리스트는 사라지고, 같은 노드들로 이루어진 하나의 리스트에 두 리스트의 원소가
차례로 들어 있다. 메모리에 값을 저장하는 문장은 `t->tail = y` 하나뿐이다.
-/

namespace VC.Verif_append1

open VC.Verif_reverse (Heap Node listrep validPointer)

/-!
## 명세

완전한 연결 리스트의 표현 술어는 `ch02_Verif_reverse.lean`의 `listrep`이다. 분리 논리로는 다음과 같다.

```
listrep (h :: hs) p  =  ∃ y,  node (h, y) p * listrep hs y
listrep []        p  =  (p = 0) ∧ emp
```

이 술어를 사용하면 `append(x, y)`가 어떤 일을 해야 하는지 간단히 명세할 수 있다. 모든 리스트 `s1`, `s2`에
대해 다음이 성립해야 한다.

  - 사전조건: `listrep s1 x * listrep s2 y`
  - 사후조건: `listrep (s1 ++ s2) r`를 만족하는 어떤 `r`을 반환

Lean 모델에서는 리스트가 차지하는 메모리를 `Heap α` 타입의 값, 즉 순회 순서대로 나열한 노드들로
표현한다. 두 리스트의 분리 논리곱은 두 힙의 노드 주소가 겹치지 않는다는 명제가 된다.
-/

def disjoint (left right : Heap α) : Prop :=
  ∀ x ∈ left.map Node.address, x ∉ right.map Node.address

/-!
## 리스트 구간

이 프로그램을 검증하려면 적절한 루프 불변식을 찾아야 한다. 특히 루프가 실행되는 과정을 따라가 보면, 각
반복에서 유지해야 할 상태를 다음 그림처럼 나타낼 수 있다. 그림은 고정폭 글꼴로 보면 정렬이 맞는다.

```
        +---+---+            +---+---+   +---+---+   +---+---+
  x ==> |   |  ===> ... ===> |   | t ==> | b | u ==> |   |  ===> ...
        +---+---+            +---+---+   +---+---+   +---+---+

      | <========= s1a =========> |       (b)       | <==== s1c ====> |
      | <============================= s1 ==========================> |

        +---+---+   +---+---+   +---+---+
  y ==> |   |  ===> |   |   ==> |   |  ===> ...
        +---+---+   +---+---+   +---+---+

      | <================ s2 =================> |
```

이 불변식을 표현하려면 주소 `x`에서 주소 `t`까지 이어지고 내용이 `s1a`인 연결 리스트 구간을 나타내는
술어가 필요하다. `listrep`는 NULL로 끝나는 연결 리스트를 나타내지만, 이 구간은 `t`에서 끝난다. 그래서
리스트 구간(list segment)을 나타내는 새 술어 `lseg`를 정의한다. 분리 논리로 쓰면 다음과 같다.

```
lseg (h :: hs) x z  =  ∃ y,  node (h, y) x * lseg hs y z
lseg []        x z  =  (x = z) ∧ emp
```

Lean 버전은 다음과 같다. 구간이 차지하는 메모리를 마지막 인수로 받는다.
-/

/-- 세그먼트는 자신의 노드를 소유하며, 마지막 포인터는 그중 한 노드를 가리킬 수도 있다. -/
-- 구간은 그 안의 노드들을 소유한다. 마지막 포인터는 이 노드들 가운데 하나를 가리킬 수 있다.
def lseg {α : Type} : List α → Nat → Nat → Heap α → Prop
  | [], x, z, h => x = z ∧ h = []
  | _ :: _, _, _, [] => False
  | a :: as, x, z, n :: ns =>
    x ≠ 0 ∧ n.address = x ∧ n.value = a ∧ x ∉ ns.map Node.address ∧ lseg as n.next z ns

/-!
이제 `lseg`의 성질 몇 가지를 증명해 보자.

#### 연습문제: 별 1개, 표준 (singleton_lseg)

주소 `x`에 있고 `next` 포인터가 `y`인 노드 하나는 `x`에서 `y`까지의 구간이다.
-/

theorem singleton_lseg (a : α) (x y : Nat) (hx : x ≠ 0) :
    lseg [a] x y [⟨x, a, y⟩] := by simp [lseg, hx]

/-!
`lseg s x y`가 나타내는 연결 리스트 구간에는 순환이 있을 수 있다는 점에 주목하자. 예를 들어 아래 그림의
구조도 `lseg [a, b] x y`를 만족한다.

```
        +---+---+   +---+---+
  x ==> | a | y ==> | b | y ====+
        +---+---+   +- -+---+   |
                      ^         |
                      |         |
                      +=========+
```

이를 형식적으로도 증명할 수 있다.
-/

theorem lseg_maybe_loop (a b : α) (x y : Nat) (hx : x ≠ 0) (hy : y ≠ 0) (hne : x ≠ y) :
    lseg [a,b] x y [⟨x,a,y⟩, ⟨y,b,y⟩] := by simp [lseg, hx, hy, hne]

/-!
그렇다면 `lseg`의 정의가 잘못된 것일까? 그렇지 않다. 순환하는 `lseg`의 끝에는 비어 있지 않은 연결
리스트를 이어 붙일 수 없기 때문이다. 예를 들어 다음 단언을 가정해 보자.

```
node (a, y) x * node (b, y) y * listrep [c] y
```

이 가정에서는 모순이 도출된다. 분리 논리곱의 처음 두 항은 순환하는 `lseg`를 구성하고, 세 번째 항은 비어
있지 않은 `listrep`를 나타낸다. 두 번째 항과 세 번째 항이 모두 주소 `y`의 노드를 소유해야 하기 때문이다.
모델로 옮기면, 나머지 메모리가 `listrep [c] y`를 만족할 때 그 메모리는 순환하는 구간과 겹칠 수밖에 없다.
-/

theorem loopy_lseg_not_bad (a b c : α) (x y : Nat) (rest : Heap α)
    (tailRep : listrep [c] y rest) :
    ¬ disjoint [⟨x,a,y⟩, ⟨y,b,y⟩] rest := by
  intro hd
  cases rest with
  | nil => exact False.elim tailRep
  | cons n ns =>
    exact hd y (by simp) (by simp [tailRep.2.1])

/-!
이제 연결 리스트 구간과 완전한 연결 리스트의 관계를 나타내는 다음 정리들을 증명할 수 있다. 첫 번째
정리는 `listrep`가 null 포인터로 끝나는 `lseg`라는 뜻이다. `lseg_lseg`에서 `lseg_list`를 얻을 때 이
정리를 쓴다.
-/

theorem lseg_listrep_equiv (xs : List α) (x : Nat) (h : Heap α) :
    lseg xs x 0 h ↔ listrep xs x h := by
  induction xs generalizing x h with
  | nil => rfl
  | cons v vs ih =>
    cases h with
    | nil => rfl
    | cons n ns => simp only [lseg, listrep, ih]

/-!
#### 연습문제: 별 1개, 표준 (lseg_lseg)

분리 논리로 쓰면 `lseg s1 x y * lseg s2 y z`에서 `lseg (s1 ++ s2) x z`가 따라온다. 증명은 첫 번째 리스트에
대한 귀납법이다. 첫 노드의 주소가 두 번째 구간에 나타나지 않음을 보일 때 두 힙이 겹치지 않는다는 조건이
필요하다.
-/

theorem lseg_lseg (xs ys : List α) (x y z : Nat) (left right : Heap α)
    (separate : disjoint left right) (ha : lseg xs x y left) (hb : lseg ys y z right) :
    lseg (xs ++ ys) x z (left ++ right) := by
  induction xs generalizing x left with
  | nil =>
    rcases ha with ⟨rfl, rfl⟩
    exact hb
  | cons a xs ih =>
    cases left with
    | nil => exact False.elim ha
    | cons n ns =>
      rcases ha with ⟨hx, address, value, fresh, rest⟩
      have rightFresh : x ∉ right.map Node.address :=
        separate x (by simp [address])
      have tailSeparate : disjoint ns right :=
        fun v hv => separate v (List.mem_cons_of_mem _ hv)
      exact ⟨hx, address, value, by simpa using And.intro fresh rightFresh,
        ih n.next ns tailSeparate rest⟩

/-!
#### 연습문제: 별 1개, 표준 (lseg_list)

마찬가지로 `lseg s1 x y * listrep s2 y`에서 `listrep (s1 ++ s2) x`가 따라온다.
-/

theorem lseg_list (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hd : disjoint left right) (ha : lseg xs x y left) (hb : listrep ys y right) :
    listrep (xs ++ ys) x (left ++ right) :=
  (lseg_listrep_equiv _ _ _).mp
    (lseg_lseg xs ys x y 0 left right hd ha ((lseg_listrep_equiv _ _ _).mpr hb))

/-!
순환이 생기지 않도록 `lseg`를 다르게 정의할 수도 있을까? 가능하다. 이 장 끝부분에서 그 정의를 살펴본다.
-/

/-!
## `listrep`에 관한 사실

`append`의 정확성으로 넘어가기 전에 `listrep`에 관한 보조정리가 몇 개 필요하다. 처음 두 개는
`ch02_Verif_reverse.lean`의 정리와 같다. 연습 삼아 여기서 다시 증명하거나, 이름 공간 `VC.Verif_reverse`에
있는 같은 이름의 정리를 사용해도 된다.
-/

theorem listrep_local_facts (contents : List α) (p : Nat) (h : Heap α) (hr : listrep contents p h) :
    p = 0 ↔ contents = [] := by sorry

theorem listrep_valid_pointer (contents : List α) (p : Nat) (h : Heap α) (hr : listrep contents p h) :
    validPointer p h := by sorry

/-!
C에서는 연결 리스트의 머리 포인터가 null인지 검사해 리스트가 비었는지 알아낸다. 따라서
`listrep contents x`가 있을 때, `x = 0`이면 `contents = []`을, `x ≠ 0`이면 `contents ≠ []`을 알아낼 수
있으면 편리하다. 다음 두 보조정리가 이 관계를 나타낸다. `append`에서 null 검사를 할 때마다 바로 이
사실이 필요하다.

#### 연습문제: 별 1개, 표준 (listrep_null)

힌트: `P ↔ Q`를 증명하는 한 가지 방법은 `constructor`나 `Iff.intro`를 적용한 뒤 `P → Q`와 `Q → P`를
각각 증명하는 것이다. 여기서는 `contents`와 `h`의 경우를 나누는 방법도 잘 통한다.
-/

theorem listrep_null (contents : List α) (h : Heap α) :
    listrep contents 0 h ↔ contents = [] ∧ h = [] := by sorry

/-!
#### 연습문제: 별 1개, 표준 (listrep_nonnull)
-/

theorem listrep_nonnull (contents : List α) (p : Nat) (h : Heap α) (hp : p ≠ 0) :
    listrep contents p h ↔ ∃ a tail next rest,
      contents = a :: tail ∧ h = ⟨p,a,next⟩ :: rest ∧
      p ∉ rest.map Node.address ∧ listrep tail next rest := by sorry

/-!
## Lean 모델

`append`의 루프는 마지막 노드까지 걸어가고, `t->tail = y`가 그 노드의 `next` 포인터를 바꾼다. 함수
`linkLast`는 노드들에 대한 재귀로 두 일을 모두 한다. `append`는 여기에 맨 앞의 null 검사를 더한다. 결과는
반환된 포인터와 최종 힙의 쌍이다.
-/

/-- 비어 있지 않은 순회에서 마지막 노드의 next 포인터를 갱신한다. -/
-- 비어 있지 않은 순회 경로에서 마지막 노드의 next 포인터를 갱신한다.
def linkLast (y : Nat) : Heap α → Heap α
  | [] => []
  | [n] => [{ n with next := y }]
  | n :: m :: ns => n :: linkLast y (m :: ns)

def append (x y : Nat) (left right : Heap α) : Nat × Heap α :=
  if x = 0 then (y, right) else (x, linkLast y left ++ right)

#eval (append 10 30 [⟨10, 1, 20⟩, ⟨20, 2, 0⟩] [⟨30, 3, 0⟩]).2.map
  fun n => (n.address, n.value, n.next)
-- ==> [(10, 1, 20), (20, 2, 30), (30, 3, 0)]

/-!
## 모델의 정확성

모델이 명세를 만족함을 증명하자. `linkLast`는 어떤 노드의 주소도 바꾸지 않으며, 비어 있지 않은 완전한
리스트를 `y`에서 끝나는 구간으로 바꾼다. 그러면 `lseg_list`로 이 구간과 두 번째 리스트를 이을 수 있다.
-/

theorem linkLast_addresses (y : Nat) (h : Heap α) :
    (linkLast y h).map Node.address = h.map Node.address := by
  induction h with
  | nil => rfl
  | cons n ns ih =>
    cases ns with
    | nil => rfl
    | cons m ms => exact congrArg (n.address :: ·) ih

theorem linkLast_segment (a : α) (xs : List α) (x y : Nat) (h : Heap α)
    (rep : listrep (a :: xs) x h) : lseg (a :: xs) x y (linkLast y h) := by
  induction xs generalizing a x h with
  | nil =>
    cases h with
    | nil => exact False.elim rep
    | cons n ns =>
      rcases rep with ⟨hn, ha, hv, _, _, rfl⟩
      exact ⟨hn, ha, hv, by simp, rfl, rfl⟩
  | cons b bs ih =>
    cases h with
    | nil => exact False.elim rep
    | cons n ns =>
      rcases rep with ⟨hn, ha, hv, hf, ht⟩
      cases ns with
      | nil => exact False.elim ht
      | cons m ms =>
        exact ⟨hn, ha, hv, by simpa only [linkLast_addresses] using hf, ih b n.next (m :: ms) ht⟩

theorem append_spec (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := append x y left right
    listrep (xs ++ ys) result.1 result.2 := by
  cases xs with
  | nil =>
    rcases hl with ⟨rfl, rfl⟩
    simpa [append] using hr
  | cons a xs =>
    have hn : x ≠ 0 := by
      cases left with
      | nil => exact False.elim hl
      | cons n ns => exact hl.1
    have hs : disjoint (linkLast y left) right := by
      simpa only [disjoint, linkLast_addresses] using hd
    simpa [append, hn] using
      lseg_list (a :: xs) ys x y (linkLast y left) right hs (linkLast_segment a xs x y left hl) hr

/-!
### 루프 불변식

`linkLast`의 재귀에는 C 루프의 두 포인터 `t`와 `u`가 드러나지 않는다. C 코드에 대한 논증이 어떻게
진행되는지 보기 위해 앞의 그림에 나온 불변식을 적어 보자. 리스트 `s1a`, `s1c`와 값 `b`에 해당하는
프로그램 변수는 없으므로 이들은 존재 양화한다. 분리 논리로 쓰면 다음과 같다.

```
∃ s1a b s1c,  (s1 = s1a ++ b :: s1c) ∧
              lseg s1a x t * node (b, u) t * listrep s1c u * listrep s2 y
```

마지막 항인 두 번째 리스트는 프레임이다. 루프는 이 메모리를 전혀 건드리지 않는다. 그래서 Lean 버전은 첫
번째 리스트가 차지하는 메모리 `left`만 다룬다. `t`에 있는 노드와 `u`에서 시작하는 리스트를 합치면 `t`에서
시작하는 리스트가 된다.
-/

def appendInv (s1 : List α) (x t u : Nat) (left : Heap α) : Prop :=
  ∃ s1a b s1c done rest,
    s1 = s1a ++ b :: s1c ∧ left = done ++ ⟨t, b, u⟩ :: rest ∧
    lseg s1a x t done ∧ listrep (b :: s1c) t (⟨t, b, u⟩ :: rest) ∧
    disjoint done (⟨t, b, u⟩ :: rest)

/-!
루프에 들어가기 전에 프로그램은 `x`가 null이 아님을 확인했으므로 `s1`은 `h :: hs` 꼴이다.
`t = x; u = t->tail;`을 실행하고 나면 `s1a`가 빈 리스트인 상태로 불변식이 성립한다.
-/

theorem appendInv_init (h : α) (hs : List α) (x : Nat) (left : Heap α)
    (rep : listrep (h :: hs) x left) : ∃ u, appendInv (h :: hs) x x u left := by
  cases left with
  | nil => exact False.elim rep
  | cons n rest =>
    obtain ⟨address, value, next⟩ := n
    rcases rep with ⟨hx, rfl, rfl, fresh, tail⟩
    exact ⟨next, [], value, hs, [], rest, rfl, rfl, ⟨rfl, rfl⟩,
      ⟨hx, rfl, rfl, fresh, tail⟩, by simp [disjoint]⟩

/-!
#### 연습문제: 별 3개, 표준 (body_append)

두 단계가 남았다. 먼저 루프 본문이다. 루프 조건이 참이므로 `u`는 null이 아니다. 따라서 `s1c`를 `c :: s1d`
꼴로 나타낼 수 있다. `t = u; u = t->tail;`을 실행한 뒤에는 불변식이 다시 성립함을 보여야 한다. 이 시점의
메모리 배치는 다음 그림과 같다.

```
                                 new t       new u
                                   |           |
                                   |           |
                 +---+---+   +---+---+   +---+---+   +---+---+
  x ==> ... ===> |   | t ==> | b | u ==> | c | z ==> |   |  ===> ...
                 +---+---+   +---+---+   +---+---+   +---+---+

      | <===== s1a =====> |   (b)         (c)      | <==== s1d ====> |
      | <========== new s1a ========> |  (new b)   | <== new s1c ==> |

        +---+---+   +---+---+   +---+---+
  y ==> |   |  ===> |   |   ==> |   |  ===> ...
        +---+---+   +---+---+   +---+---+
      | <================ s2 =================> |
```

다음 반복에서 `s1a`의 값은 `s1a ++ [b]`이고, `b`의 값은 `c`, `s1c`의 값은 `s1d`가 된다. 포인터 `t`는 `u`로,
`u`는 `z`로 바뀐다. 이 값들을 존재 양화된 변수의 증거로 제시하라. 남은 목표에는 `List.append_assoc`,
`singleton_lseg`, `lseg_lseg`가 유용하다.

결론에는 `u->tail`을 안전하게 읽을 수 있다는 것, 즉 주소 `u`에 노드가 있다는 것도 들어 있다.
-/

theorem appendInv_step (s1 : List α) (x t u : Nat) (left : Heap α) (hu : u ≠ 0)
    (inv : appendInv s1 x t u left) :
    ∃ n ∈ left, n.address = u ∧ appendInv s1 x u n.next left := by sorry

/-!
루프를 빠져나왔으므로 루프 조건은 거짓이다. 즉, `u`는 null 포인터다. 따라서 `s1c = []`이고
`s1 = s1a ++ [b]`이다. 이어서 프로그램은 `t->tail = y`를 실행한다. 다음 보조정리는 `linkLast`가 정확히 이
일을 한다는 것을 보여 준다. `t`가 마지막 노드이면 그 노드의 `next` 포인터만 바뀐다.
-/

theorem linkLast_append_singleton (y : Nat) (done : Heap α) (n : Node α) :
    linkLast y (done ++ [n]) = done ++ [{ n with next := y }] := by
  induction done with
  | nil => rfl
  | cons m ms ih =>
    cases ms with
    | nil => rfl
    | cons k ks => exact congrArg (m :: ·) ih

/-!
이제 논증을 마무리하라. `singleton_lseg`, `lseg_lseg`, `lseg_list` 가운데 필요한 보조정리를 골라 사용하라.
-/

theorem appendInv_exit (s1 s2 : List α) (x y t : Nat) (left right : Heap α)
    (inv : appendInv s1 x t 0 left) (tailRep : listrep s2 y right)
    (apart : disjoint left right) :
    listrep (s1 ++ s2) x (linkLast y left ++ right) := by sorry

/-!
세 정리를 합치면 루프의 모든 실행 경로를 다룬 셈이다. 불변식은 시작할 때 성립하고, 한 번 반복해도
유지되며, 끝날 때는 여기에서 사후조건이 나온다. 다만 루프가 종료한다는 것까지 말하지는 않는다. 부분
정확성을 다루는 분리 논리에서도 종료는 증명하는 내용에 포함되지 않는다.
-/

/-!
## 추가 연습문제: 리스트 구간의 성질 증명하기

`append`를 다루는 데는 `lseg`에 관한 추론 규칙 `singleton_lseg`, `lseg_lseg`, `lseg_list` 세 개면
충분하다. 다음 연습문제에서는 `lseg`의 다른 중요한 성질을 증명한다.

#### 연습문제: 별 1개, 표준 (lseg2listrep)

다음 두 연습문제는 `lseg_listrep_equiv`의 두 방향이다. 그 정리를 쓰지 말고 각각 귀납법으로 직접 증명하라.
-/

theorem lseg2listrep (xs : List α) (x : Nat) (h : Heap α) :
    lseg xs x 0 h → listrep xs x h := by sorry

/-!
#### 연습문제: 별 1개, 표준 (listrep2lseg)
-/

theorem listrep2lseg (xs : List α) (x : Nat) (h : Heap α) :
    listrep xs x h → lseg xs x 0 h := by sorry

/-!
Lean에서는 같은 힙들에 대해 성립하는 두 술어가 동치일 뿐 아니라 서로 같다. 함수 외연성 `funext`와 명제
외연성 `propext`에서 이 사실이 따라온다.
-/

theorem lseg_listrep_eq (xs : List α) (x : Nat) :
    (lseg xs x 0 : Heap α → Prop) = listrep xs x :=
  funext fun h => propext (lseg_listrep_equiv xs x h)

/-!
#### 연습문제: 별 2개, 표준 (lseg_lseg_inv)
-/

/-- 세그먼트에서 중간 주소를 찾아 두 개의 독립적인 힙으로 나눈다. -/
theorem lseg_lseg_inv (s1 s2 : List α) (x z : Nat) (h : Heap α)
    (rep : lseg (s1 ++ s2) x z h) :
    ∃ y h1 h2, h = h1 ++ h2 ∧ disjoint h1 h2 ∧ lseg s1 x y h1 ∧ lseg s2 y z h2 := by sorry

/-!
#### 연습문제: 별 2개, 표준 (loopy_lseg_no_connection)

이 문제는 `loopy_lseg_not_bad`를 일반화한 것이다. 비어 있지 않은 구간이 자신의 시작점으로 돌아온다면 다른
비어 있지 않은 구간을 이어 붙일 수 없다.
-/

theorem loopy_lseg_no_connection (s1 s2 : List α) (x z : Nat) (h1 h2 : Heap α)
    (nonempty1 : s1 ≠ []) (nonempty2 : s2 ≠ [])
    (loop : lseg s1 x x h1) (next : lseg s2 x z h2) : ¬ disjoint h1 h2 := by sorry

/-!
## 추가 연습문제: 순환이 없는 리스트 구간

다음 연습문제에서는 연결 리스트 구간을 나타내는 다른 술어를 사용해 앞의 증명을 다시 작성해 보자. 앞에서 본
것처럼 `lseg` 술어는 순환 구조도 허용한다. 리스트 구간에 대한 직관과 다소 어긋나는 부분이다. 다음과 같이
정의하면 순환을 허용하지 않을 수 있다.
-/

def nt_lseg (xs : List α) (x y : Nat) (h : Heap α) : Prop :=
  lseg xs x y h ∧ y ∉ h.map Node.address

/-!
여기서 nt는 ‘닿지 않는다(no-touch)’는 뜻이다. 마지막 포인터가 구간의 어떤 노드에도 닿지 않는다. 이 술어를
`lseg`처럼 재귀적으로 정의할 수도 있다. 이때는 구간이 비어 있지 않은 경우에 `x ≠ z`라는 조건을 하나 더
요구한다. 다음 두 정리는 우리 정의가 이 재귀 등식을 만족함을 보여 준다. 추가된 조건이 순환을 막는다.
-/

theorem nt_lseg_nil (x z : Nat) (h : Heap α) : nt_lseg [] x z h ↔ x = z ∧ h = [] := by
  constructor
  · exact fun r => r.1
  · rintro ⟨rfl, rfl⟩
    exact ⟨⟨rfl, rfl⟩, by simp⟩

theorem nt_lseg_cons (a : α) (as : List α) (x z : Nat) (n : Node α) (ns : Heap α) :
    nt_lseg (a :: as) x z (n :: ns) ↔
      x ≠ z ∧ x ≠ 0 ∧ n.address = x ∧ n.value = a ∧ x ∉ ns.map Node.address ∧
        nt_lseg as n.next z ns := by
  simp only [nt_lseg, lseg, List.map_cons, List.mem_cons, not_or]
  constructor
  · rintro ⟨⟨hx, ha, hv, hf, hr⟩, hz, hn⟩
    exact ⟨fun e => hz (by rw [ha, e]), hx, ha, hv, hf, hr, hn⟩
  · rintro ⟨hz, hx, ha, hv, hf, hr, hn⟩
    exact ⟨⟨hx, ha, hv, hf, hr⟩, fun e => hz (by rw [← ha, e]), hn⟩

example (a b : α) : lseg [a, b] 1 2 [⟨1, a, 2⟩, ⟨2, b, 2⟩] ∧
    ¬ nt_lseg [a, b] 1 2 [⟨1, a, 2⟩, ⟨2, b, 2⟩] := by simp [nt_lseg, lseg]

/-!
`nt_lseg`와 `lseg`에는 각각 다른 추론 규칙이 적용된다. 다음 그림을 보면 `lseg_lseg`에 대응하는 규칙이
`nt_lseg`에서는 성립하지 않는다는 것을 알 수 있다.

```
        +---+---+   +---+---+   +---+---+   +---+---+
  x ==> | a | u ==> | b | y ==> | c | v ==> | d | u ===+
        +---+---+   +- -+---+   +---+---+   +---+---+  |
                      ^                                |
                      |                                |
                      +================================+
```

이 예에서는 `[a, b]`와 `[c, d]`가 각각 순환 없는 연결 리스트 구간에 저장되어 있지만, 둘을 잇고 나면 순환이
생긴다. 일반적으로 `nt_lseg s1 x y`와 `nt_lseg s2 y z`가 각각 순환 없는 구간을 나타내더라도 두 단언의 분리
논리곱만으로는 전체 구조에 순환이 없다고 보장할 수 없다. 주소 `z`가 이미 `nt_lseg s1 x y` 안에서 쓰이고
있을 수 있기 때문이다. 그림을 `x = 1`, `u = 2`, `y = 3`, `v = 4`로 놓고 정리로 쓰면 다음과 같다.
-/

theorem nt_lseg_concat_loop (a b c d : α) :
    let left : Heap α := [⟨1, a, 2⟩, ⟨2, b, 3⟩]
    let right : Heap α := [⟨3, c, 4⟩, ⟨4, d, 2⟩]
    nt_lseg [a, b] 1 3 left ∧ nt_lseg [c, d] 3 2 right ∧ disjoint left right ∧
      ¬ nt_lseg [a, b, c, d] 1 2 (left ++ right) := by
  simp [nt_lseg, lseg, disjoint]

/-!
`nt_lseg`를 다룰 때는 다음 추론 규칙들이 유용하다. 규칙마다 구간 뒤에 오는 메모리, 즉 완전한 리스트나 셀
하나가 함께 나온다. 그 메모리 덕분에 마지막 포인터가 구간 바깥에 있음을 알 수 있다.

#### 연습문제: 별 2개, 표준, 선택 (nt_lseg)
-/

theorem singleton_nt_lseg (a : α) (x y : Nat) (hx : x ≠ 0) (contents : List α)
    (tailHeap : Heap α) (tailRep : listrep contents y tailHeap)
    (separated : disjoint [⟨x,a,y⟩] tailHeap) :
    nt_lseg [a] x y [⟨x,a,y⟩] ∧ listrep contents y tailHeap := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (singleton_nt_lseg')
-/

theorem singleton_nt_lseg' (a b : α) (x y z : Nat) (hx : x ≠ 0) (hy : y ≠ 0)
    (separated : disjoint [⟨x,a,y⟩] [⟨y,b,z⟩]) : nt_lseg [a] x y [⟨x,a,y⟩] := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (nt_lseg_nt_lseg)

힌트: 이 보조정리는 정보를 너무 일찍 버리면 증명할 수 있던 목표조차 증명할 수 없게 되는 대표적인 예다.
주소 `z`의 셀은 결론에 나오지 않으므로 `lastCell`을 무시하고 싶어진다. 그러나 `nt_lseg_concat_loop`에서
보듯이 이 가정이 없으면 명제는 거짓이다.
-/

theorem nt_lseg_nt_lseg (s1 s2 : List α) (a : α) (x y z u : Nat) (h1 h2 : Heap α)
    (hs1 : nt_lseg s1 x y h1) (hs2 : nt_lseg s2 y z h2)
    (separated : disjoint h1 h2) (hz : z ≠ 0)
    (lastCell : disjoint (h1 ++ h2) [⟨z,a,u⟩]) :
    nt_lseg (s1 ++ s2) x z (h1 ++ h2) := by sorry

/-!
#### 연습문제: 별 2개, 표준, 선택 (nt_lseg_list)
-/

theorem nt_lseg_list (s1 s2 : List α) (x y : Nat) (h1 h2 : Heap α)
    (hs1 : nt_lseg s1 x y h1) (hs2 : listrep s2 y h2) (separated : disjoint h1 h2) :
    listrep (s1 ++ s2) x (h1 ++ h2) := by sorry

/-!
#### 연습문제: 별 3개, 표준, 선택 (body_append_alter1)

이제 루프 불변식에서 `lseg`를 `nt_lseg`로 바꾸어 `append`의 정확성을 다시 증명해 보자. `append_spec`은
사용하지 말자. `appendInv`를 본떠 불변식을 직접 정의하고 네 가지를 확인하라. 루프 직전의 상태에서 불변식이
따라오는지, 루프 조건을 안전하게 평가할 수 있는지, 본문을 실행해도 불변식이 유지되는지, 루프 뒤의 명령들이
사후조건을 만족시키는지 살펴보면 된다. 모델에서 루프 조건의 평가는 `u`와 `0`을 비교하는 것뿐이므로 이
항목은 증명할 것이 없다. 그런 다음 아직 순회하지 않은 부분에 대해 귀납법을 적용하라.
-/

/-- 루프 불변식을 nt_lseg로 구성하는 두 번째 증명 연습. -/
theorem body_append_alter1 (xs ys : List α) (x y : Nat) (left right : Heap α)
    (hl : listrep xs x left) (hr : listrep ys y right) (hd : disjoint left right) :
    let result := append x y left right
    listrep (xs ++ ys) result.1 result.2 := by sorry

/-!
### 이 장에서 보인 것

`append_spec`은 Lean 함수 `append`가 메모리 모델 위에서 명세를 만족함을 보여 준다. `appendInv`에 관한
정리들은 C 루프의 단계를 따라가며 불변식이 적절한지 확인한다. C 함수가 실제로 이 단계를 수행하고 C
프로그램의 실제 메모리가 `Heap`처럼 동작한다는 것은 설명했을 뿐 증명하지 않았다.
-/

end VC.Verif_append1
