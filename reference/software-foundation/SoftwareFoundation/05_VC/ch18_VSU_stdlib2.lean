import SoftwareFoundation.«05_VC».ch16_VSU_stdlib

/-!
# C로 구현한 malloc/free/exit

`ch16_VSU_stdlib`에서는 `malloc`, `free`, `exit`를 외부 함수로 공리화했다. 이번 장에서는 세 함수를 평범한 C 함수로 구현한 것을
살펴본다. 이 과정에서 모듈 내부에서만 사용하는 전역 변수를 어떻게 관리하는지도 다룬다.

C 코드에서는 하나의 `stdlib.h` 인터페이스에 대해 `stdlib.c`와 `stdlib2.c`가 서로 독립적인 두 구현을 제공한다. Lean에서도 하나의
명세 `mallocFreeASI`(`ch13_Spec_stdlib`), 곧 malloc/free 추상 명세 인터페이스가 있고 두 구현을 모두 이 명세에 비추어 본다.

이 장의 Lean 코드도 C 코드가 아니라 모델에 관한 것이며 두 층으로 이루어진다.

  - 할당기의 _실행 가능한_ 모델. 전역 변수를 수 두 개와 리스트로 나타낸다. 이 모델에서는 `malloc`과 `free`가 불변식을 보존한다는
    것을 증명한다.
  - `ch13_Spec_stdlib`의 힙 위에서 정의한 할당기의 _추상 술어_. 이 술어들에 대해 `MallocFreeAPD`가 요구하는 사실을 증명하고, 전역
    변수의 초깃값이 `memMgr`를 만족함을 증명한다.

둘 사이의 연결은 증명하지 않는다. 힙 위의 프로그램으로 본 `malloc`과 `free`의 본문이 이 술어들로 쓴 `mallocSpec`과 `freeSpec`을
만족한다는 사실이다. 아래에서 이것이 필요한 곳에서는 전제로 둔다.

## C 프로그램

다음은 C 프로그램이다. `pool`, `pool_index`, `freelist`는 모듈 전체에서 사용하는 전역 변수이지만 클라이언트가 직접 조작하지 않도록
내부에 둔다. 초깃값에도 의미가 있다. `pool_index=0`, `freelist=NULL`로 초기화하고 `pool`은 암시적으로 0으로 채워, 할당기의 초기
상태를 나타낸다.

```c
/* stdlib2.c */
#include <stddef.h>
#include "stdlib.h"

struct cell {struct cell *a, *b, *c, *d;};

#define N 80000

struct cell pool[N];
int pool_index = 0;
struct cell *freelist=NULL;

void *malloc (size_t n) {
  struct cell *p;
  if (n>sizeof(struct cell)) return NULL;
  if (freelist) {
    p = freelist;
    freelist = p->a;
  } else if (pool_index < N) {
    p = pool+pool_index++;
  } else p=NULL;
  return (void* ) p;
}

void free (void *p) {
  struct cell *pp = p;
  if (pp==NULL) return;
  pp->a = freelist;
  freelist=pp;
}

void exit (int n) {
  while (1) ;
}
```

이 `malloc`이 할당할 수 있는 크기는 0바이트부터 `sizeof(struct cell)`바이트까지, 즉 최대 네 워드다. 이보다 큰 블록을 요청하면
`NULL`을 반환하며, 이는 `malloc`의 명세가 허용하는 동작이다. 풀에 들어갈 수 있는 셀 수도 N=80000으로 제한되어 있어, 남은 셀이
없으면 `malloc`이 `NULL`을 반환한다.

`exit()` 함수는 무한히 반복한다. 따라서 부분 정확성을 다루는 논리에서는 사후조건 `False`를 만족한다.
-/

namespace VC.VSU_stdlib2

/-!
## Lean 모델: 프로그램으로 본 할당기

할당기의 상태는 레코드 `Pool`이다. 필드 `next`는 C 변수 `pool_index`에 해당한다. `next`부터의 셀은 아직 내준 적이 없다.
`freeCells`는 `freelist`에서 시작하는 연결 리스트다. 셀은 C 배열 `pool`에서 0부터 세는 인덱스로 나타낸다. 따라서 여기서 인덱스 `0`은
평범한 셀이고 `NULL`은 `none`으로 나타낸다.
-/

structure Pool where
  next : Nat
  freeCells : List Nat
  deriving Repr, DecidableEq

def capacity : Nat := 80000

def initial : Pool := ⟨0, []⟩

/-!
`malloc`과 `free`는 C 코드의 경우를 하나씩 따라간다. 매개변수 `pointerBytes`는 `sizeof(struct cell *)`이므로 셀의 크기는
`4 * pointerBytes`다.
-/

def malloc (pointerBytes n : Nat) (pool : Pool) : Option Nat × Pool :=
  if n > 4 * pointerBytes then (none, pool)
  else match pool.freeCells with
    | p :: rest => (some p, { pool with freeCells := rest })
    | [] => if pool.next < capacity then
              (some pool.next, { pool with next := pool.next + 1 })
            else (none, pool)

def free (p : Option Nat) (pool : Pool) : Pool :=
  match p with
  | none => pool
  | some ptr => { pool with freeCells := ptr :: pool.freeCells }

/-!
첫 할당에서는 풀에서 셀 0을 꺼낸다. 해제한 셀은 풀을 다시 건드리기 전에 재사용한다. 네 워드보다 큰 요청은 실패하고 상태를 바꾸지
않는다.
-/

#eval malloc 8 7 initial
-- ==> (some 0, { next := 1, freeCells := [] })

#eval malloc 8 7 (free (some 0) (malloc 8 7 initial).2)
-- ==> (some 0, { next := 1, freeCells := [] })

#eval malloc 8 33 initial
-- ==> (none, { next := 0, freeCells := [] })

/-!
`exit`는 무한히 반복하므로 호출자에게 반환하는 전이가 없다. 관계가 비어 있다.
-/

def exit (_code : Int) (_before : Pool) (_result : Unit) (_after : Pool) : Prop := False

/-!
### 상수에 관한 보충 설명

건너뛰어도 좋다. 수 80000은 C 소스에 나오고 `capacity`의 정의에도 다시 나온다. 누군가 C 프로그램을 바꾸면 Lean 모델도 잊지 않고
바꿔야 한다. C 전역 변수에 대한 기술이 Lean에 있다면 거기서 수를 꺼낼 수 있다. 다음이 `stdlib2.c`에서 생성된 것이라고 하자.
-/

namespace Digression

structure GlobalArray where
  elementWords : Nat
  length : Nat

def poolVariable : GlobalArray := ⟨4, 80000⟩

/-!
당연해 보이는 정의도 동작하지만 `N₁`을 펼치면 수가 아니라 투영이 나온다.
-/

def N₁ : Nat := poolVariable.length

#print N₁
-- ==> def VC.VSU_stdlib2.Digression.N₁ : Nat :=
-- poolVariable.length

/-!
수 자체를 저장하려면 Lean이 정의를 처리하는 동안 계산하게 하면 된다. 아래에서 `?n`은 아직 모르는 수다. 전술 `dsimp`가
`?n = poolVariable.length`의 오른쪽을 `80000`으로 줄이고, 이어서 `rfl`이 `?n`을 정한다.
-/

def N₂ : { n : Nat // n = poolVariable.length } := by
  refine ⟨?n, ?eq⟩
  case eq =>
    dsimp only [poolVariable]
    exact rfl

#print N₂
-- ==> def VC.VSU_stdlib2.Digression.N₂ : { n // n = poolVariable.length } :=
-- ⟨80000, N₂._proof_1⟩

/-!
또 하나 신경 쓸 점은 증명에서 이런 상수를 실수로 펼치지 않게 하는 것이다. `@[irreducible]`로 표시한 정의는 `rfl`이나 `decide`가
펼치지 못한다. 증명에서는 필요할 때만 등식을 명시적으로 사용한다.
-/

@[irreducible] def N : Nat := N₂.val

theorem N_eq : N = 80000 := by
  unfold N
  rfl

example : N = 80000 := by
  fail_if_success rfl
  exact N_eq

example (i : Nat) (h : i < N) : i < 80001 := by
  rw [N_eq] at h
  omega

/-!
전술 `omega`는 `capacity` 같은 평범한 정의도 모르는 수로 취급한다. 그래서 이때도 값을 알려 주어야 한다.
-/

example (i : Nat) (h : i < capacity) : i < 80001 := by
  fail_if_success omega
  simp only [capacity] at h
  omega

end Digression

/-!
보충 설명은 여기까지다. 건너뛰길 잘했다는 생각이 들지 않는가? 이 장에서는 `capacity`의 단순한 정의를 그대로 쓴다.

## 모델의 정확성

할당기는 어떤 상태에 있을 수 있을까? 불변식은 `next`가 배열의 범위를 벗어나지 않고, 같은 셀이 가용 목록에 두 번 나오지 않으며, 가용
목록에 있는 셀은 모두 전에 내준 적이 있다는 것이다.
-/

def WellFormed (pool : Pool) : Prop :=
  pool.next ≤ capacity ∧ pool.freeCells.Nodup ∧ ∀ p ∈ pool.freeCells, p < pool.next

/-!
### 연습문제: 별 3개, 표준 (stdlib2_body_malloc)

`malloc`이 불변식을 보존함을 증명하자. `malloc`의 정의와 같은 방식으로 경우를 나누면 된다.
-/

theorem mallocPreserves (pointerBytes n : Nat) (pool : Pool) (h : WellFormed pool) :
    WellFormed (malloc pointerBytes n pool).2 := by
  sorry

/-!
### 연습문제: 별 3개, 표준 (stdlib2_body_free)

`free`가 불변식을 보존함을 증명하자. 전제 `live`와 `owned`는 그 셀을 전에 내준 적이 있고 아직 해제되지 않았다는 뜻이다. 분리
논리에서는 이런 조건을 따로 적을 필요가 없다. `free`를 호출하는 쪽이 토큰과 블록을 소유해야 하는데, 가용 목록에 있는 블록은 메모리
관리자의 것이기 때문이다.
-/

theorem freePreserves (p : Nat) (pool : Pool) (h : WellFormed pool)
    (live : p < pool.next) (owned : p ∉ pool.freeCells) :
    WellFormed (free (some p) pool) := by
  sorry

/-!
### 연습문제: 별 2개, 표준 (stdlib2_body_exit)

`Pool`을 힙으로 해석하는 방식이 무엇이든 이 `exit`가 인터페이스의 계약을 만족함을 증명하자.
-/

theorem bodyExit (m : VC.Spec_stdlib.Memory Pool) (code : Int) :
    VC.Spec_stdlib.CorrectReturn (exit code) (VC.Spec_stdlib.exitSpec m code) := by
  sorry

/-!
### 전역 데이터 초기화

단위는 비공개 전역 변수로 자신의 지역 상태를 구성할 수 있다. 클라이언트는 이 변수들에 직접 접근하지 않아야 하며, 분리 논리에서는
모두 하나의 추상 술어로 묶어야 한다. 전역 변수들의 구체적인 초깃값이 특정 추상 상태를 표현할 수 있으므로, 단위는 그 초깃값들이 추상
술어가 허용하는 상태를 올바로 표현한다는 증명도 제공해야 한다. 클라이언트는 어떤 변수가 있는지 몰라도 이 사실을 사용할 수 있다.

### 연습문제: 별 2개, 표준 (stdlib2_initialize)

이 판에는 증명이 작성되어 있다. 실행 가능한 모델에서는 초기 상태의 풀이 불변식을 만족한다는 뜻이다.
-/

theorem initializePool : WellFormed initial := by
  simp [WellFormed, initial, capacity]

/-!
## Lean 모델: 할당기의 추상 술어

이제 두 번째 층으로 넘어가 이 할당기의 `MallocFreeAPD`를 만든다. 포인터는 다시 주소이고 `0`이 `NULL`이다.
-/

open VC.Spec_stdlib
variable {H : Type} {m : Memory H}

/-!
`PoolLayout`은 이 모듈의 C 데이터를 단언으로 어떻게 읽는지 정한다.

  - `cell`은 `struct cell`의 메모리 배치다.
  - `freeCell p q`는 필드 `a`의 값이 `q`이고 나머지 필드의 값은 정하지 않은 셀이 `p`에 있다는 뜻이다.
  - `poolIndex i`는 변수 `pool_index`의 값이 `i`라는 뜻이다.
  - `unusedSuffix i k`는 배열 `pool`에서 인덱스 `i`부터 셀 `k`개가 내용을 정하지 않은 채 있다는 뜻이다.
  - `freelistHead p`는 변수 `freelist`의 값이 `p`라는 뜻이다.
-/

structure PoolLayout (H : Type) where
  cell : Layout H
  freeCell : Nat → Nat → Assertion H
  poolIndex : Nat → Assertion H
  unusedSuffix : Nat → Nat → Assertion H
  freelistHead : Nat → Assertion H

/-!
### 가용 목록

앞에서와 같이 표현 술어를 정의하자. 먼저 가용 목록부터 다룬다. 이는 `ch14_VSU_stack`에서와 마찬가지로 연결 리스트다. 가용 셀의
내용은 중요하지 않으므로 술어에는 셀의 개수 `n`만 나온다.
-/

def freelistrep {H : Type} {m : Memory H} (fields : PoolLayout H) : Nat → Nat → Assertion H
  | 0, p => fun h => p = 0 ∧ m.emp h
  | n + 1, p => fun h => ∃ q, m.mallocCompatible fields.cell.size p ∧
      sep m (fields.freeCell p q) (freelistrep (m := m) fields n q) h

/-!
### 토큰

사용자가 `p = malloc(7);`을 실행했다고 하자. 그러면 `p`는 새로 할당한 7바이트 블록을 가리킨다. 이때 `p`의 토큰은 무엇을 나타낼까?

  - 보통 `free(p)`가 블록 크기를 알아낼 방법이 필요하다. 예를 들어 주소 `p` 바로 앞의 헤더 워드에 크기를 저장할 수 있다. 물론 다른
    방법도 있다. 이런 헤더 워드가 있다면 보통 토큰이 나타내는 영역에 포함된다. 여기서는 모든 블록의 크기가 같으므로 헤더가 필요
    없다.
  - 메모리 관리자의 가용 목록에는 `sizeof(struct cell)` 크기의 블록만 들어 있다. 포인터가 4바이트이면 16바이트, 8바이트이면
    32바이트다. `malloc(7)`이 블록을 둘로 나누면 토큰은 오프셋 7부터 끝까지인 두 번째 조각을 나타낸다. 아래 정의에 나오는
    `memoryBlock`이 바로 이 부분이다.
  - 토큰에는 주소 `p`와 크기 `n`에 대한 순수 명제도 들어 있다. `free()`가 나뉘었던 두 조각을 다시 하나의 블록으로 합칠 때 이 성질을
    사용한다.
-/

def mallocTokenSz {H : Type} {m : Memory H} (fields : PoolLayout H) (n : Int) (p : Nat) : Assertion H :=
  fun h => fields.cell.fieldCompatible p ∧ m.mallocCompatible fields.cell.size p ∧
    0 ≤ n ∧ n ≤ fields.cell.size ∧ m.memoryBlock (fields.cell.size - n) (p + n.toNat) h

/-!
### memMgr 정의하기

`memMgr`는 클라이언트 관점의 추상 술어로, 이 모듈의 전역 상태 변수 `pool`, `pool_index`, `freelist`에 들어 있는 내용을 기술한다.
인덱스, 첫 가용 셀의 주소, 가용 셀의 개수는 모두 존재 양화하므로 밖에서는 보이지 않는다.
-/

def memMgr {H : Type} {m : Memory H} (fields : PoolLayout H) : Assertion H := fun h =>
  ∃ i p count, i ≤ capacity ∧
    sep m (sep m (sep m (fields.poolIndex i) (fields.unusedSuffix i (capacity - i)))
      (fields.freelistHead p)) (freelistrep (m := m) fields count p) h

/-!
`WellFormed`와 비교해 보자. `i`가 `next`의 역할을 하고 `count`는 `freeCells`의 길이다. 가용 셀이 서로 다르다는 조건은 따로 적을
필요가 없다. `freelistrep` 안의 분리 결합이 이미 셀들을 떼어 놓기 때문이다.

### 술어의 성질

증명에는 C 메모리에 관한 규칙이 몇 가지 필요하다. `ch14_VSU_stack`에서처럼 이 규칙들은 가정한다.
-/

structure PoolLayoutLaws (m : Memory H) (fields : PoolLayout H) : Prop where
  cellPositive : 0 < fields.cell.size
  validBlock : ∀ n p h, 0 < n → m.memoryBlock n p h → m.validPointer p h
  compatiblePrefix : ∀ n p, 0 ≤ n → n ≤ fields.cell.size →
    m.mallocCompatible fields.cell.size p → m.mallocCompatible n p
  freeCellPtr : ∀ p q h, fields.freeCell p q h → p ≠ 0 ∧ m.validPointer p h
  nullValid : ∀ h, m.emp h → m.validPointer 0 h
  validLeft : ∀ p a b h, m.split a b h → m.validPointer p a → m.validPointer p h

/-!
가용 목록의 머리가 널인 것과 목록이 빈 것은 동치이고, 머리는 유효한 포인터다. 원문에서는 이에 해당하는 두 보조정리가 연습문제다.
증명을 읽기 전에 직접 해 보아도 좋다.
-/

theorem freelistFacts (fields : PoolLayout H) (laws : PoolLayoutLaws m fields) (n p : Nat)
    (h : H) (rep : freelistrep (m := m) fields n p h) :
    (n = 0 ↔ p = 0) ∧ m.validPointer p h := by
  cases n with
  | zero =>
    obtain ⟨rfl, he⟩ := rep
    exact ⟨Iff.rfl, laws.nullValid h he⟩
  | succ n =>
    obtain ⟨q, _, a, b, hab, ha, _⟩ := rep
    obtain ⟨hp, valid⟩ := laws.freeCellPtr p q a ha
    exact ⟨by simp [hp], laws.validLeft p a b h hab valid⟩

/-!
#### 연습문제: 별 2개, 표준 (malloc_token_properties)

`MallocFreeAPD`가 토큰에 요구하는 두 사실이다. 여기에는 증명이 작성되어 있으니 먼저 직접 해 보자. 첫 번째에서는 `n ≤ 0`과 `0 ≤ n`에서
`n = 0`만 남고, 그러면 토큰이 셀 전체라는 점에 주목하자.
-/

theorem tokenValidPointer (fields : PoolLayout H) (laws : PoolLayoutLaws m fields)
    (n : Int) (p : Nat) (hn : n ≤ 0) :
    Entails (mallocTokenSz (m := m) fields n p) (m.validPointer p) := by
  intro h ht
  obtain ⟨_, _, lower, _, block⟩ := ht
  have zero : n = 0 := by omega
  subst n
  apply laws.validBlock fields.cell.size p h laws.cellPositive
  simpa using block

theorem tokenLocalFacts (fields : PoolLayout H) (laws : PoolLayoutLaws m fields)
    (n : Int) (p : Nat) (h : H) (ht : mallocTokenSz (m := m) fields n p h) :
    m.mallocCompatible n p :=
  laws.compatiblePrefix n p ht.2.2.1 ht.2.2.2.1 ht.2.1

/-!
이제 APD의 구성 요소가 모두 갖추어졌다.
-/

def mallocFreeAPD (fields : PoolLayout H) (laws : PoolLayoutLaws m fields) : MallocFreeAPD m where
  memMgr := memMgr (m := m) fields
  token := mallocTokenSz (m := m) fields
  valid := tokenValidPointer fields laws
  compatible := tokenLocalFacts fields laws

/-!
### 초깃값

`globalInitializer`는 프로그램이 시작할 때의 힙을 기술한다. 풀의 모든 셀이 미사용 상태이고, `pool_index`는 0이며, 가용 목록의 머리는
`NULL`이다. `main`이 실행되기 전에 C 프로그램의 메모리에 있는 내용이 이것이다.
-/

def globalInitializer {H : Type} {m : Memory H} (fields : PoolLayout H) : Assertion H :=
  sep m (sep m (sep m (fields.poolIndex 0) (fields.unusedSuffix 0 capacity))
    (fields.freelistHead 0)) m.emp

/-!
이 값들은 메모리 관리자의 올바른 상태를 나타낸다. `i = 0`, `p = 0`이고 가용 목록이 비어 있는 상태다.
-/

theorem initializeGlobals (fields : PoolLayout H) :
    Entails (globalInitializer (m := m) fields) (memMgr (m := m) fields) := by
  intro h hh
  obtain ⟨a, b, hab, globals, empty⟩ := hh
  refine ⟨0, 0, 0, Nat.zero_le _, a, b, hab, ?_, rfl, empty⟩
  simpa using globals

/-!
`ch16_VSU_stdlib`의 `initialize`는 빈 힙에서 시작하는 가정이었다. 반면 이것은 정리이고, 모듈의 변수가 들어 있는 힙에서 시작한다.

## 단위 구성하기

이제 앞에서와 같은 방식으로 구성 요소를 조립할 수 있다. 함수들의 동작 `calls`와, 이들이 이 장의 APD로 쓴 세 계약을 만족한다는 증명이
있으면 `ch16_VSU_stdlib`에서와 같은 인터페이스의 구현을 얻는다.
-/

theorem mallocFreeVSU (fields : PoolLayout H) (laws : PoolLayoutLaws m fields)
    (calls : VC.VSU_stdlib.LibraryCalls H)
    (bodyMalloc : ∀ n, CorrectReturn (calls.malloc n) (mallocSpec (mallocFreeAPD fields laws) n))
    (bodyFree : ∀ n p, CorrectReturn (calls.free p) (freeSpec (mallocFreeAPD fields laws) n p))
    (bodyExit : ∀ n, CorrectReturn (calls.exit n) (exitSpec m n)) :
    VC.VSU_stdlib.Implements calls (mallocFreeASI (mallocFreeAPD fields laws)) :=
  ⟨bodyMalloc, bodyFree, bodyExit⟩

/-!
세 전제는 C 함수 본문의 검증이 들어갈 자리다. 이 판에서는 전제로 남겨 둔다. 그 대신 위의 연습문제에서는 `malloc`과 `free`의 실행
가능한 모델이 할당기의 상태를 올바르게 유지한다는 것을 증명한다.

## 다음 장: `ch19_VSU_main2`
-/

end VC.VSU_stdlib2
