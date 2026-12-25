import SoftwareFoundation.«05_VC».ch13_Spec_stdlib
import SoftwareFoundation.«05_VC».ch08_Hashfun
import SoftwareFoundation.«05_VC».ch07_Verif_strlib
import SoftwareFoundation.«05_VC».ch05_Verif_append1

/-!
# hash.c 모델의 정확성

원서의 이 장에서는 CompCert의 C 의미론 위에 세운 Verified Software Toolchain(VST)을 사용해, C 프로그램 `hash.c`가
`ch08_Hashfun`의 함수형 모델을 구현한다는 것을 증명한다. 함수형 모델이 문자열을 키로 쓰는 키-값 맵으로서 올바르게
동작한다는 증명과 이를 합치면 `hash.c`의 동작이 올바르다는 결론을 얻는다.

여기서도 두 층으로 이루어진 논증을 그대로 따르지만, 아래층은 C 프로그램이 아니라 Lean 모델이다. 모델에는 주소와
연결된 셀, 2^32에서 처음으로 돌아가는 카운터가 명시적으로 나오고, C 코드를 한 단계씩 따라가는 Lean 함수들이 있다.
이 함수들이 `ch08_Hashfun`과 일치한다는 명제를 세우고 일부를 증명한다. **이 파일에는 C 프로그램 자체에 관한 증명이
없다.** Lean 함수가 C 코드를 따른다는 점은 둘을 나란히 읽으며 확인해야 한다. C 코드를 다루는 대목에서는 그런 증명을
어떻게 구성하는지 설명한다.

이 파일에는 수준이 다른 두 모델이 있다.

  - `VC.Verif_hash`는 구체적인 모델이다. 힙은 순회 순서대로 놓은 노드의 리스트이며, 함수 `hashCString`, `newTable`,
    `readTable`, `incrBucket`, `incrTable`은 직접 실행할 수 있다.
  - `VC.Verif_hash.Spatial`은 추상적인 모델이다. 임의의 메모리 위에서 단언들을 분리 논리곱 `sep`으로 결합한다. C
    수준의 명세를 적고, 프레임, 구조체 필드, 빈자리가 있는 자료구조를 살펴보는 데 쓴다.

## C 프로그램

`hash.c` 전체는 `ch08_Hashfun`의 첫머리에 있다. 타입은 다음과 같고, 각 함수는 그 함수를 다루는 절에서 다시 보여
준다.

```c
struct cell {
  char *key;
  unsigned int count;
  struct cell *next;
};

enum {N = 109};

struct hashtable {
  struct cell *buckets[N];
};
```
-/

/-!
## 명세

### C 문자열 라이브러리에서 가져오는 명세

이 프로그램은 문자열 함수 세 개를 호출한다(`ch07_Verif_strlib` 참조). 아래에서 `cstring s p`는 주소 `p`부터 `s`의
바이트들이 놓여 있고 그 뒤에 0 바이트가 온다는 뜻이다. `s`의 바이트 가운데 0은 없다. `*`는 분리 논리곱이며, 양쪽은
메모리의 서로 겹치지 않는 부분을 나타낸다.

| 함수 | 사전조건 | 사후조건 |
| --- | --- | --- |
| `strcmp(p1, p2)` | `cstring s1 p1 * cstring s2 p2` | `i = 0 ↔ s1 = s2`인 `i`를 반환하고 메모리는 그대로다 |
| `strcpy(d, p)` | `s.length < n`이고, `d`의 쓸 수 있는 `n`바이트 `*` `cstring s p` | `d`를 반환한다. `d`에는 `s`와 0 바이트가 차례로 들어 있고, 그 뒤의 내용은 정하지 않는다 |
| `strlen(p)` | `cstring s p` | `s.length`를 반환하고 메모리는 그대로다 |

`ch07_Verif_strlib`에서는 이 함수들의 Lean 모델에 관해 이에 대응하는 명제를 `body_strcmp`, `strcpy_spec`,
`strlen_spec`으로 적었다.

### 메모리에 관한 단언

우리 함수들의 명세를 적으려면 C 데이터에 관한 단언이 필요하다. `ch13_Spec_stdlib`는 임의의 타입 `H`의 힙에 대한 술어
`Assertion H`, 분리 논리곱 `sep m`, 사전조건과 사후조건의 쌍인 `Contract` 타입을 정의한다. 구조체 `Layouts`는 여기에
struct, 배열, 포인터를 해석하는 단언을 더한다. 이 단언들은 매개변수로 받으며, 이 파일에서 C 메모리의 바이트로부터
직접 구성하지는 않는다. `L.cellAt kp count next p`는 `p`에 있는 struct의 세 필드에 해당 값이 들어 있다는 뜻이고,
`L.tableAt ps p`는 `p`에 있는 테이블의 버킷 배열에 포인터 `ps`가 들어 있다는 뜻이다. `L.pointerAt q r`는 주소 `r`에
있는 포인터 변수의 값이 `q`라는 뜻이다.
-/

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib
open VC.Hashfun (Key Bucket Contents)

/-- C의 문자열, 구조체, 배열, 포인터에 대한 해석을 받는다. 메모리 관리자와 malloc 토큰은 `ch13_Spec_stdlib`와
    동일한 메모리 자원을 사용한다. -/
structure Layouts (H : Type) where
  stringArray : Nat → Layout H
  cell : Layout H
  table : Layout H
  cstring : Key → Nat → Assertion H
  cellAt : Nat → Int → Nat → Nat → Assertion H
  tableAt : List Nat → Nat → Assertion H
  pointerAt : Nat → Nat → Assertion H

variable {H : Type} {m : Memory H} (M : MallocFreeAPD m) (L : Layouts H)

/-!
### 문자열 함수: 복사와 해시

`hash`는 문자열의 해시를 32비트 값으로 반환하고 문자열은 건드리지 않는다. `copy_string`은 새 복사본을 반환한다.
호출한 쪽은 새 문자열과 함께 그것을 해제할 권한, 즉 malloc 토큰을 받는다.
-/

def hashSpec (key : Key) (s : Nat) : Contract H Int where
  pre := L.cstring key s
  post := fun result h => result = VC.Hashfun.hashfun key % VC.Hashfun.modulus ∧ L.cstring key s h

def copyStringSpec (key : Key) (s : Nat) : Contract H Nat where
  pre := sep m (L.cstring key s) M.memMgr
  post := fun p => sep m (L.cstring key s) (sep m (L.cstring key p)
    (sep m (mallocToken M (L.stringArray (key.length+1)) p) M.memMgr))

/-!
### 해시 테이블의 자료구조

표현 술어는 수학적 값과 메모리에 놓인 자료구조 사이의 관계를 나타낸다. `listCell`은 네 부분으로 이루어진다.

  - 키 포인터 `kp`는 키를 담은 문자열, 즉 널 문자로 끝나는 char 배열을 가리킨다.
  - 키 문자열에는 해제 권한을 나타내는 malloc 토큰이 있다.
  - 연결 리스트의 _cons_ 셀은 키 포인터 `kp`, 정수 `count`, 다음 원소를 가리키는 포인터 `next`를 담는다.
  - cons 셀은 `malloc`으로 할당했으므로 `free`로 해제할 수 있어야 한다. malloc 토큰은 그 셀을 해제할 권한을
    나타낸다.

포인터 `kp`는 존재 양화사로 숨긴다. 필드가 `unsigned int`이므로 횟수는 2^32를 법으로 한 값으로 저장한다.
-/

def listCell (key : Key) (count : Int) (next p : Nat) : Assertion H :=
  fun h => ∃ kp,
    sep m (L.cstring key kp) (sep m (mallocToken M (L.stringArray (key.length+1)) kp)
      (sep m (L.cellAt kp (count % VC.Hashfun.modulus) next p) (mallocToken M L.cell p))) h

/-!
#### 연습문제: 별 1개, 표준 (listcell_fold)

구체적인 `kp`에 대해 네 부분이 갖춰지면 `listCell`이 된다.
-/

theorem listcell_fold (key : Key) (kp : Nat) (count : Int) (next p : Nat) :
    Entails (sep m (L.cstring key kp)
      (sep m (mallocToken M (L.stringArray (key.length+1)) kp)
       (sep m (L.cellAt kp (count % VC.Hashfun.modulus) next p) (mallocToken M L.cell p))))
      (listCell M L key count next p) := by sorry

/-!
`listRep`는 버킷 하나 전체를 나타낸다. 빈 버킷은 메모리를 전혀 소유하지 않는 널 포인터이고, 비어 있지 않은 버킷은
셀 하나와 그 셀과 분리된 나머지 리스트로 이루어진다. `listboxrep`는 cons 셀을 가리키는 포인터가 저장된 칸, 곧
포인터의 포인터를 나타낸다. `tableRep`는 테이블을 나타낸다. 버킷의 내용과 첫 셀을 가리키는 포인터를 짝지은 쌍의
리스트가 있고, 배열에는 그 포인터들이 들어 있으며, 버킷들은 서로 분리되어 있고 배열과도 분리되어 있다.
-/

def listRep : Bucket → Nat → Assertion H
  | [], p => fun h => p = 0 ∧ m.emp h
  | (key,count) :: rest, p =>
    fun h => ∃ next, sep m (listCell M L key count next p) (listRep rest next) h

def listboxrep (al : Bucket) (r : Nat) : Assertion H :=
  fun h => ∃ p, sep m (L.pointerAt p r) (listRep M L al p) h

def tableRep (contents : Contents) (p : Nat) : Assertion H :=
  fun h => ∃ buckets : List (Bucket × Nat),
    contents = buckets.map Prod.fst ∧
    sep m (mallocToken M L.table p)
      (sep m (L.tableAt (buckets.map Prod.snd) p)
        (buckets.foldr (fun b suffix => sep m (listRep M L b.1 b.2) suffix) m.emp)) h

/-!
#### 연습문제: 별 2개, 표준 (hashtable_rep_hints)

테이블을 나타내는 포인터는 유효하다. C 코드에서 그 포인터를 `NULL`과 비교할 수 있는 근거가 이것이다. 가정들은 배열
단언이 있으면 그 주소가 유효하고, 유효한 포인터는 어느 쪽에 메모리를 더해도 여전히 유효하다는 뜻이다. (이
연습문제의 나머지 절반인 `hashtable_rep_local_facts`는 아래의 구체적인 모델에서 다룬다.)
-/

theorem hashtable_rep_valid_pointer (contents : Contents) (p : Nat)
    (tableValid : ∀ ptrs a, Entails (L.tableAt ptrs a) (m.validPointer a))
    (weakenLeft : ∀ a (P : Assertion H), Entails (sep m (m.validPointer a) P) (m.validPointer a))
    (weakenRight : ∀ a (P : Assertion H), Entails (sep m P (m.validPointer a)) (m.validPointer a)) :
    Entails (tableRep M L contents p) (m.validPointer p) := by sorry

/-!
### 해시 테이블의 함수 명세

각 명세는 함수에 어떤 메모리가 필요하고 무엇을 돌려주는지를 나타낸다. 언급하지 않은 메모리는 건드리지 않는데, 이
부분을 _프레임_이라고 한다. `get`의 결과와 `incr`의 효과는 함수형 모델로 적는다.

횟수를 늘리는 두 함수에는 사전조건이 하나 더 있다. 현재 횟수가 2^32 - 1보다 작아야 한다. 이 조건이 없으면 C의
카운터가 0으로 돌아가 함수형 모델의 정수와 더는 일치하지 않을 수 있다.
-/

def newTableSpec : Contract H Nat where
  pre := M.memMgr
  post := fun p => sep m (tableRep M L VC.Hashfun.empty_table p) M.memMgr

def newCellSpec (key : Key) (s : Nat) (count : Int) (next : Nat) : Contract H Nat where
  pre := sep m (L.cstring key s) M.memMgr
  post := fun p => sep m (listCell M L key count next p) (sep m (L.cstring key s) M.memMgr)

def getSpec (p : Nat) (contents : Contents) (s : Nat) (key : Key) : Contract H Int where
  pre := sep m (tableRep M L contents p) (L.cstring key s)
  post := fun result h => result = VC.Hashfun.hashtable_get key contents % VC.Hashfun.modulus ∧
    sep m (tableRep M L contents p) (L.cstring key s) h

def incrListSpec (r : Nat) (al : Bucket) (s : Nat) (key : Key) : Contract H Unit where
  pre := fun h => VC.Hashfun.list_get key al < (2^32 : Int)-1 ∧
    sep m (listboxrep M L al r) (sep m (L.cstring key s) M.memMgr) h
  post := fun _ => sep m (listboxrep M L (VC.Hashfun.list_incr key al) r)
    (sep m (L.cstring key s) M.memMgr)

def incrSpec (p : Nat) (contents : Contents) (s : Nat) (key : Key) : Contract H Unit where
  pre := fun h => VC.Hashfun.hashtable_get key contents < (2^32 : Int)-1 ∧
    sep m (tableRep M L contents p) (sep m (L.cstring key s) M.memMgr) h
  post := fun _ => sep m (tableRep M L (VC.Hashfun.hashtable_incr key contents) p)
    (sep m (L.cstring key s) M.memMgr)

/-!
이 계약들은 명세를 정확하게 기록한다. 그러나 여기에는 C 의미론이 없으므로 C 함수가 계약을 만족한다는 명제를 Lean에서
세울 수는 없다. 아래의 정리들은 구체적인 모델의 Lean 함수에 관한 것이다.
-/

end VC.Verif_hash.Spatial

/-!
## Lean 모델

### 주소가 있는 셀과 테이블

구체적인 모델은 `ch02_Verif_reverse`의 리스트를 다시 사용한다. `Node`에는 주소, 값, 다음 노드의 주소가 있고 주소 0은
널 포인터다. `listrep xs p h`는 `h`의 노드들이 순서대로 `p`에서 시작하는 리스트를 이루며 그 값이 `xs`라는 뜻이다. 해시
테이블의 셀에는 키와 카운터가 들어 있다. 두 가지를 단순화했다. 키의 바이트들은 포인터를 거치지 않고 셀에 직접
저장하며, malloc 토큰은 생략한다.
-/

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Heap Node listrep)

/-- 해시 테이블의 셀에 저장되는 키 바이트열과 기계 정수 카운터. -/
abbrev Cell := Key × Int

/-- 함수형 모델의 항목에 대해 기계가 저장하는 값이다. 카운터에는 정수의 하위 32비트만 들어간다. -/
def machineCell (kv : Cell) : Cell := (kv.1, kv.2 % VC.Hashfun.modulus)

/-- 버킷 하나를 나타낸다. 키는 C 문자열의 내용이므로 0 바이트를 포함하지 않는다. -/
def cellrep (contents : Bucket) (p : Nat) (heap : Heap Cell) : Prop :=
  listrep (contents.map machineCell) p heap ∧ ∀ kv ∈ contents, (0 : UInt8) ∉ kv.1

/-!
`BucketImage`는 배열의 한 칸에 담긴 포인터 `first`와 거기서 도달할 수 있는 노드들을 묶은 것이다. 표현 술어
`hashtable_rep`는 버킷이 `N`개이고, 각 칸이 해당 버킷을 나타내며, 테이블 전체에서 같은 주소를 두 번 쓰지 않는다는
뜻이다. 마지막 조건이 분리 논리곱의 역할을 한다.
-/

structure BucketImage where
  first : Nat
  nodes : Heap Cell

def bucketsRep : Contents → List BucketImage → Prop
  | [], [] => True
  | entries :: rest, image :: images => cellrep entries image.first image.nodes ∧ bucketsRep rest images
  | _, _ => False

def hashtable_rep (contents : Contents) (table : List BucketImage) : Prop :=
  contents.length = VC.Hashfun.N ∧
  bucketsRep contents table ∧
  (table.flatMap fun image => image.nodes.map Node.address).Nodup

/-!
### 함수 수준의 연산

C 함수에서 기대하는 결과를 같은 이름으로 적어 두자. `ch08_Hashfun`의 연산들이며, `copy_string`의 결과는 새 문자열의
바이트들이다.
-/

def copy_string (key : Key) : List UInt8 := key ++ [0]

theorem copy_string_spec (key : Key) (noZero : (0 : UInt8) ∉ key) :
    VC.Verif_strlib.cstring key (copy_string key) := ⟨noZero, rfl⟩

def get (key : Key) (table : Contents) : Int := VC.Hashfun.hashtable_get key table

def incr_list (key : Key) (bucket : Bucket) := VC.Hashfun.list_incr key bucket

def incr (key : Key) (table : Contents) := VC.Hashfun.hashtable_incr key table

theorem incr_list_get (key : Key) (bucket : Bucket) :
    VC.Hashfun.list_get key (incr_list key bucket) = VC.Hashfun.list_get key bucket + 1 := by
  induction bucket with
  | nil => simp [incr_list, VC.Hashfun.list_get, VC.Hashfun.list_incr]
  | cons kv tail ih =>
    obtain ⟨k, count⟩ := kv
    by_cases same : key = k <;>
      simp [incr_list, VC.Hashfun.list_get, VC.Hashfun.list_incr, same] at ih ⊢
    all_goals assumption

end VC.Verif_hash

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap validPointer)
open VC.Verif_append1 (disjoint)

/-!
### 표현 술어에 관한 사실

`list_cell`은 셀 하나를 나타낸다. C 코드를 다룰 때는 두 사실을 거듭 사용한다. 셀의 주소는 널이 아니며, 유효한
포인터다.
-/

def list_cell (key : Key) (count : Int) (next p : Nat) (h : Heap Cell) : Prop :=
  p ≠ 0 ∧ (0 : UInt8) ∉ key ∧ h = [⟨p,machineCell (key,count),next⟩]

theorem list_cell_local_facts (key : Key) (count : Int) (next p : Nat) (h : Heap Cell)
    (rep : list_cell key count next p h) : p ≠ 0 := rep.1

theorem list_cell_valid_pointer (key : Key) (count : Int) (next p : Nat) (h : Heap Cell)
    (rep : list_cell key count next p h) : validPointer p h := by
  rcases rep with ⟨_, _, rfl⟩
  exact Or.inr (by simp)

/-!
#### 연습문제: 별 2개, 표준 (listrep_hints)

버킷을 가리키는 포인터는 버킷이 비어 있을 때, 그리고 그때에만 널이다. 이 포인터는 항상 유효하다.
-/

theorem listrep_local_prop (entries : Bucket) (p : Nat) (h : Heap Cell)
    (rep : cellrep entries p h) : p = 0 ↔ entries = [] := by sorry

theorem listrep_valid_pointer (entries : Bucket) (p : Nat) (h : Heap Cell)
    (rep : cellrep entries p h) : validPointer p h := by sorry

/-!
다음 사실도 독자에게 남겨 둔다. 셀 하나를 리스트 앞에 붙이는 것으로, 두 힙이 서로 겹치지 않아야 한다.
-/

theorem listrep_fold (key : Key) (count : Int) (p next : Nat) (entries : Bucket)
    (hd tl : Heap Cell) (cell : list_cell key count next p hd)
    (tailRep : cellrep entries next tl) (apart : disjoint hd tl) :
    cellrep ((key,count) :: entries) p (hd ++ tl) := by sorry

/-!
#### 연습문제: 별 2개, 표준 (hashtable_rep_hints), 이어서

표현된 테이블에는 함수형 버킷이 `N`개일 뿐 아니라 배열의 칸도 `N`개다.
-/

theorem hashtable_rep_local_facts (contents : Contents) (table : List BucketImage)
    (rep : hashtable_rep contents table) :
    contents.length = VC.Hashfun.N ∧ table.length = VC.Hashfun.N := by sorry

/-!
## 모델의 정확성: `hash`, `copy_string`, `new_cell`

이 절을 시작하기 전에 `ch07_Verif_strlib`에서 적어도 `strlen`을 다루는 부분까지는 직접 풀어 보라.

### hash

```c
unsigned int hash (char *s) {
  unsigned int n=0;
  unsigned int i=0;
  int c=s[i];
  while (c) {
    n = n*65599u+(unsigned)c;
    i++;
    c=s[i];
  }
  return n;
}
```

`hashCString`은 메모리에 있는 바이트를 읽으며 이 루프를 따라간다. 첫 0 바이트에서 멈추고, 0 바이트를 찾지 못한 채
버퍼의 끝을 지나면 `none`을 반환한다.
-/

def hashCString (h : Int) : Key → Option Int
  | [] => none
  | c :: cs =>
    if c = 0 then some h else
    hashCString ((h * 65599 + VC.Hashfun.signedByte c) % VC.Hashfun.modulus) cs

#eval hashCString 0 (copy_string (VC.Verif_strlib.string_to_list_byte "the"))
-- ==> some 965156977

#eval hashCString 0 (VC.Verif_strlib.string_to_list_byte "the")
-- ==> none

/-!
루프를 재귀 함수로 적었으므로 증명은 문자열에 대한 귀납법이 된다. 이때 명제를 초깃값 0이 아니라 임의의 누산값 `a`로
일반화해야 한다. 이 일반화가 루프 불변식에 해당한다.
-/

theorem body_hash (key buffer : Key) (s : VC.Verif_strlib.cstring key buffer) :
    hashCString 0 buffer = some (VC.Hashfun.hashfun key) := by
  rcases s with ⟨hz,rfl⟩
  suffices work : ∀ (xs : Key) (a : Int), (0 : UInt8) ∉ xs →
      hashCString a (xs ++ [0]) = some (VC.Hashfun.hashfun_aux a xs) by
    exact work key 0 hz
  intro xs
  induction xs with
  | nil => intro a _; rfl
  | cons x xs ih =>
    intro a h
    have hx : x ≠ 0 := fun e => h (by simp [e])
    have ht : (0 : UInt8) ∉ xs := fun hm => h (List.mem_cons_of_mem _ hm)
    simp [hashCString, hx, VC.Hashfun.hashfun_aux, ih _ ht]

/-!
#### 연습문제: 별 3개, 표준 (body_hash)

C 코드에 관한 증명에서는 대신 인덱스 `i`에 관한 루프 불변식을 쓴다.

  - `0 ≤ i ≤ key.length`다.
  - 변수 `n`의 값은 `hashfun (key.take i)`다.
  - 변수 `c`의 값은 바이트 `(key ++ [0])[i]`다.

`c`는 문자열 전체를 `int`로 변환한 리스트의 원소로 적기보다 `key ++ [0]`의 원소로 적는 편이 좋다. 그러면 식에 바이트가
드러나고, 문자열 안에 있는 경우와 종료 문자에 있는 경우를 같은 꼴로 다룰 수 있다.

한 번의 반복이 불변식에서 `n`에 관한 부분을 보존함을 증명하라. 보조정리 `VC.Hashfun.hashfun_snoc`이 유용하다.
-/

theorem hash_loop_step (key : Key) (i : Nat) (n : Int) (hi : i < key.length)
    (inv : n = VC.Hashfun.hashfun (key.take i)) :
    (n * (65599 : Int) + VC.Hashfun.signedByte ((key ++ [0])[i]'(by simp; omega))) %
        VC.Hashfun.modulus =
      VC.Hashfun.hashfun (key.take (i+1)) := by sorry

/-!
### copy_string

```c
char *copy_string (char *s) {
  int i,n = strlen(s)+1;
  char *p = malloc(n);
  if (!p) exit(1);
  strcpy(p,s);
  return p;
}
```

모델은 `ch07_Verif_strlib`의 `strlen`과 `strcpy`를 호출한다. 매개변수 `alloc`은 `malloc`을 나타낸다. `alloc n`은 새
블록이며 그 바이트들은 어떤 값이든 될 수 있다.
-/

def copyCString (alloc : Nat → List UInt8) (src : List UInt8) : Option (List UInt8) := do
  let n ← VC.Verif_strlib.strlen src
  VC.Verif_strlib.strcpy src (alloc (n + 1))

/-!
#### 연습문제: 별 3개, 표준 (body_copy_string)

`alloc`에 관한 가정은 블록의 크기가 요청한 만큼이라는 것뿐이다. C 코드에 관한 증명에서는 `strlen(s)+1`이 오버플로하지
않는다는 것도 보여야 한다. 문자열이 종료 문자까지 포함해 메모리에 들어 있으므로 `key.length + 1`은 가능한 크기다.
-/

theorem body_copy_string (key src : List UInt8) (alloc : Nat → List UInt8)
    (size : ∀ n, (alloc n).length = n) (s : VC.Verif_strlib.cstring key src) :
    ∃ copy, copyCString alloc src = some copy ∧ VC.Verif_strlib.cstring key copy := by sorry

/-!
### new_cell

```c
struct cell *new_cell (char *key, int count, struct cell *next) {
  struct cell *p = (struct cell *)malloc(sizeof(struct cell));
  if (!p) exit(1);
  p->key = copy_string(key);
  p->count = count;
  p->next = next;
  return p;
}
```

여기서 `fresh`는 `malloc`이 반환한 주소다. 주소가 널일 때의 결과 `none`은 `exit` 호출을 나타낸다. 모델의 셀에는 키의
내용을 저장하므로 복사본에서 종료 문자는 뺀다.
-/

def newCell (alloc : Nat → List UInt8) (src : List UInt8) (count : Int) (next fresh : Nat) :
    Option (Heap Cell) :=
  if fresh = 0 then none
  else do
    let copy ← copyCString alloc src
    some [⟨fresh, machineCell (copy.dropLast, count), next⟩]

/-!
#### 연습문제: 별 3개, 표준 (body_new_cell)
-/

theorem body_new_cell (key src : List UInt8) (alloc : Nat → List UInt8) (count : Int)
    (next fresh : Nat) (size : ∀ n, (alloc n).length = n)
    (s : VC.Verif_strlib.cstring key src) (allocated : fresh ≠ 0) :
    ∃ cell, newCell alloc src count next fresh = some cell ∧
      list_cell key count next fresh cell := by sorry

/-!
## 모델의 정확성: `new_table`

```c
struct hashtable *new_table (void) {
  int i;
  struct hashtable *p = (struct hashtable *)malloc(sizeof(struct hashtable));
  if (!p) exit(1);
  for (i=0; i<N; i++) p->buckets[i]=NULL;
  return p;
}
```

### 자료구조 술어에 관한 보조정리

#### 연습문제: 별 2개, 표준 (iter_sepcon_hints)

표현된 테이블의 모든 칸에는 널이거나 그 버킷이 소유한 셀을 가리키는 포인터가 들어 있다.

힌트: 귀납법과 앞에서 증명한 버킷 하나에 관한 사실을 사용하라.
-/

theorem iter_sepcon_listrep_local_facts (contents : Contents) (table : List BucketImage)
    (rep : bucketsRep contents table) :
    ∀ image ∈ table, validPointer image.first image.nodes := by sorry

end VC.Verif_hash

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib

variable {H : Type}

/-!
#### 연습문제: 별 2개, 표준 (iter_sepcon_split3)

`iterSep m f xs`는 리스트 `xs`의 모든 원소 `x`에 대한 `f x`를 분리 논리곱으로 묶은 것이다. 인덱스 `i`의 버킷을 다루려면
이를 `i` 앞부분, `i`의 원소, 그 뒷부분으로 나눈다.
-/

def iterSep (m : Memory H) (f : α → Assertion H) (xs : List α) : Assertion H :=
  xs.foldr (fun x P => sep m (f x) P) m.emp

/-!
힌트: 먼저 왼쪽의 `xs`를 `xs.take i ++ xs.drop i`로 다시 쓰라. `List.take_append_drop`과 `List.drop_eq_getElem_cons`가
유용하다. 이어 붙인 리스트에 `iterSep`을 적용하면 어떻게 되는지에 관한 보조정리도 필요하다. 마지막에는 가정으로 주어진
분리 논리곱의 법칙들을 사용하라.
-/

theorem iter_sepcon_split3 (m : Memory H) (f : α → Assertion H) (xs : List α)
    (i : Nat) (hi : i < xs.length)
    (assoc : ∀ P Q R : Assertion H, sep m (sep m P Q) R = sep m P (sep m Q R))
    (unitLaw : ∀ P : Assertion H, sep m P m.emp = P ∧ sep m m.emp P = P) :
    iterSep m f xs =
      sep m (sep m (iterSep m f (xs.take i)) (f xs[i])) (iterSep m f (xs.drop (i+1))) := by sorry

end VC.Verif_hash.Spatial

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap validPointer)
open VC.Verif_append1 (disjoint)

/-!
### 배열을 초기화하는 루프

이 함수의 루프 불변식은 일부만 초기화된 배열을 나타낸다. 앞의 `i`칸에는 널이 들어 있고 나머지 `N - i`칸은 아직
초기화되지 않았다. 초기화되지 않은 칸은 `none`으로 적는다.
-/

def partialBuckets (i : Nat) : List (Option Nat) :=
  List.replicate i (some 0) ++ List.replicate (VC.Hashfun.N - i) none

/-!
#### 연습문제: 별 2개, 표준 (body_new_table)

먼저 대입 `p->buckets[i]=NULL`이 불변식을 보존함을 보여라. 증명 과정에서 `List.replicate (i + 1) (some 0)`을
`List.replicate i (some 0) ++ List.replicate 1 (some 0)`으로 나누어야 한다. `List.replicate_append_replicate`를
오른쪽에서 왼쪽으로 적용해 다시 쓰면 된다.
-/

theorem new_table_loop_step (i : Nat) (hi : i < VC.Hashfun.N) :
    (partialBuckets i).set i (some 0) = partialBuckets (i + 1) := by sorry

/-!
루프가 끝나면 `i = N`이고 모든 칸에 널이 들어 있다. 이것이 셀을 하나도 소유하지 않는 테이블 `newTable`이다. 다음
보조정리는 `body_new_table`의 마지막 증명 단계에서 유용하다.
-/

def newTable : List BucketImage := List.replicate VC.Hashfun.N ⟨0,[]⟩

theorem body_new_table_helper (n : Nat) :
    bucketsRep (List.replicate n []) (List.replicate n ⟨0,[]⟩) := by sorry

theorem body_new_table : hashtable_rep VC.Hashfun.empty_table newTable := by sorry

/-!
## 모델의 정확성: `get`

```c
unsigned int get (struct hashtable *table, char *s) {
  unsigned int h = hash(s);
  unsigned int b = h % N;
  struct cell *p = table->buckets[b];
  while (p) {
    if (strcmp(p->key, s)==0)
      return p->count;
    p=p->next;
  }
  return 0;
}
```

`scanBucket`은 이 루프를 모델링한다. 각 노드에 저장된 주소를 따라가면서 키를 비교하며, 주소가 예상한 노드로 이어지지
않으면 `none`으로 실패한다. `readTable`은 키를 해시하고 배열의 칸을 읽은 뒤 루프를 시작한다.
-/

/-- 노드에 저장된 주소를 따라가면서 키를 비교한다. 유효하지 않은 next는 실패한다. -/
def scanBucket (key : Key) (p : Nat) : Heap Cell → Option Int
  | [] => if p = 0 then some 0 else none
  | n :: ns =>
    if p = 0 ∨ n.address ≠ p then none
    else if n.value.1 = key then some n.value.2 else scanBucket key n.next ns

def readTable (key : Key) (table : List BucketImage) : Option Int := do
  let img ← table[VC.Hashfun.bucketIndex key VC.Hashfun.N]?
  scanBucket key img.first img.nodes

/-!
### 빈자리가 있는 리스트로 보는 순회

#### 연습문제: 별 2개, 표준 (listrep_traverse)

'매직 완드를 프레임으로 사용하는 방법'(https://www.cs.princeton.edu/~appel/papers/wand-frame.pdf)을 적용해 연결
리스트 순회를 분리 논리에서 분석한다.

순회 도중에는 원래 리스트의 시작부터 현재 위치 직전까지를 '빈자리가 하나 있는 연결 리스트'로 볼 수 있다. 현재 포인터가
가리키는 나머지 리스트가 바로 그 자리를 채운다. 빈자리가 있는 구조는 매직 완드, 즉 분리 함의를 사용해 (빈자리를 채울
구조 -* 전체 자료구조)로 표현한다. 빈자리를 채울 구조를 분리 논리곱으로 결합하면 원래 자료구조를 얻는다는 뜻이다.

    hole * (hole -* data-structure) ⊢ data-structure

루프에 들어가기 전의 사전조건은 `listrep b0 p0 * other_stuff`와 같은 꼴이다. 루프를 몇 번 돌고 나면 다음과 같은 상태가
된다.

    listrep b p * (listrep b p -* listrep b0 p0) * other_stuff

루프를 돌다가 `p == NULL`에 도달하면 다음 상태가 된다.

    listrep [] 0 * (listrep [] 0 -* listrep b0 p0) * other_stuff

구체적인 모델에서 완드는 노드 리스트에 관한 명제다. 노드들 `hd` 뒤에, 이와 겹치지 않으면서 `P`를 만족하는 어떤 노드들
`tl`을 이어 붙여도 `Q`를 만족한다는 뜻이다.
-/

def cellWand (P Q : Heap Cell → Prop) (hd : Heap Cell) : Prop :=
  ∀ tl, disjoint hd tl → P tl → Q (hd ++ tl)

/-!
완드에 관한 두 가지 일반 규칙은 모든 `P`, `Q`, `R`에 대해 성립한다. 첫째는 빈자리를 채우는 규칙으로, 분리 논리에서는
완드의 _긍정 논법_이라고 한다. 둘째는 빈자리가 있는 구조를 빈자리가 있는 다른 구조에 끼워 넣는 규칙이다.
-/

theorem cellWand_apply {P Q : Heap Cell → Prop} {hd tl : Heap Cell}
    (hole : cellWand P Q hd) (apart : disjoint hd tl) (filler : P tl) : Q (hd ++ tl) :=
  hole tl apart filler

theorem cellWand_compose {P Q R : Heap Cell → Prop} {outer inner : Heap Cell}
    (outerHole : cellWand Q R outer) (innerHole : cellWand P Q inner)
    (apart : disjoint outer inner) : cellWand P R (outer ++ inner) := by
  intro tl separate filler
  rw [List.append_assoc]
  apply outerHole
  · intro a inOuter inRest
    rw [List.map_append, List.mem_append] at inRest
    rcases inRest with inInner | inTail
    · exact apart a inOuter inInner
    · exact separate a (by rw [List.map_append]; exact List.mem_append_left _ inOuter) inTail
  · exact innerHole tl
      (fun a inInner => separate a (by rw [List.map_append]; exact List.mem_append_right _ inInner))
      filler

/-!
이 연습문제의 `listrep_traverse` 보조정리들은 순회를 시작하는 방법, 한 단계를 진행하는 방법, 순회를 마치는 방법을
차례로 보여 준다.
-/

theorem listrep_traverse_start (p : Nat) (al : Bucket) :
    cellWand (cellrep al p) (cellrep al p) [] := by sorry

theorem listrep_traverse_step (al : Bucket) (key : Key) (count : Int) (p next : Nat)
    (hd : Heap Cell) (cell : list_cell key count next p hd) :
    cellWand (cellrep al next) (cellrep ((key,count) :: al) p) hd := by sorry

/-!
다음 보조정리에서는 순회가 `p`에 있는 셀에 도달했다. 앞에는 빈자리가 있는 구조가, 뒤에는 나머지 리스트가 있다. 힌트:
`listrep_traverse_step`, `cellWand_compose`, `cellWand_apply`를 사용하라.
-/

theorem listrep_traverse_step_example (key : Key) (count : Int) (al b0 : Bucket) (q p p0 : Nat)
    (before cell rest : Heap Cell)
    (hole : cellWand (cellrep ((key,count) :: al) p) (cellrep b0 p0) before)
    (here : list_cell key count q p cell) (tailRep : cellrep al q rest)
    (apart : disjoint before (cell ++ rest)) (apart' : disjoint cell rest) :
    cellrep b0 p0 (before ++ (cell ++ rest)) := by sorry

theorem listrep_traverse_finish (al : Bucket) (p : Nat) (hd tl : Heap Cell)
    (wandRep : cellWand (cellrep [] 0) (cellrep al p) hd)
    (emptyRep : cellrep [] 0 tl) (apart : disjoint hd tl) :
    cellrep al p (hd ++ tl) := by sorry

/-!
#### 연습문제: 별 3개, 표준 (body_get)

먼저 C 함수에 관한 증명을 단계별로 따라가 본 다음, `readTable`에 관한 정리를 증명한다.

**버킷 찾기.** `h % N`을 계산하고 나면 세 가지 사실을 가정에 추가해 두는 것이 좋다. `hashfun_inrange`에 따르면 해시값은
`unsigned int`의 범위 안에 있으므로 기계가 계산한 나머지는 수학적 나머지와 같다. 인덱스는 `N`보다 작다. 그리고
테이블에는 칸이 `N`개 있다(`hashtable_rep_local_facts`). 이렇게 가정으로 적어 두면 뒤에서 필요할 때 `omega`와 `simp`가
사용할 수 있다.

**`table->buckets[b]` 읽기.** C 식을 평가하다가 오류가 날 수 있으므로 읽기에는 항상 증명 의무가 따른다. `b`가 배열 범위
안에 있고 배열의 `b`번째 원소가 초기화되어 있어야 한다. 위의 세 사실로 이를 해결한다. 모델에서는 이 의무가 `table[i]?`로
나타나며, 범위를 벗어나면 `none`이 된다.

**버킷 떼어 내기.** 루프는 버킷 하나만 살펴본다. `iter_sepcon_split3`를 쓰면 그 버킷을 앞뒤의 버킷들과 분리할 수 있다. 다른
버킷들과 배열, 테이블의 malloc 토큰은 루프가 끝나야 다시 필요하므로 프레임으로 떼어 두었다가 마지막에 되찾는다. 이를
허용하는 규칙이 아래의 `sep_frame`이다.

**루프 불변식.** 이제 연결 리스트를 따라가는 while 루프에 도달했다. 포인터 `p0`는 수열 `b0`를 나타내는 리스트의 시작을
가리킨다. 루프가 진행되면 변수 `p`가 링크를 따라 이동하면서 점점 짧아지는 나머지 수열 `b`를 가리킨다. `p0`에서 `p`까지의
리스트 구간은 매직 완드 식 `listrep b p -* listrep b0 p0`로 나타낸다. 이 힙 조각에 `listrep b p`를 나타내는 힙 조각을
결합하면 전체 리스트 `listrep b0 p0`를 얻는다는 뜻이다. 불변식은 다음을 만족하는 `b`와 `p`가 있다는 명제다.

  - 프로그램 변수 `p`에는 포인터 `p`가 들어 있다.
  - 메모리는 프레임, 문자열 `s`, 빈자리가 있는 자료구조, 그 빈자리를 채우는 구조로 이루어진다.
  - `b`와 `b0` 사이에 어떤 관계가 성립한다. 이 관계를 직접 찾아보라. 리스트를 따라가며 찾는 키와 일치하지 않는 키를
    지나쳐도 `list_get`이 반환할 결과는 달라지지 않는다.

**루프의 증명 의무.**

  - 사전조건에서 불변식이 따라온다. `listrep_traverse_start`가 이에 해당한다.
  - 루프 조건식을 오류 없이 평가할 수 있다. `p`가 널이거나 유효한 포인터이기 때문이다.
  - 루프 본문이 불변식을 보존한다. 연결 리스트 순회에서 흔히 그렇듯이 `p->key`를 역참조하려는데, 아는 것은
    `listrep b p`뿐이다. 이를 펼쳐야 하지만 `b`가 비어 있지 않을 때만 도움이 되므로 경우를 나눈다. `b = []`이면 `p`가
    널이므로 루프 조건과 모순된다. `b = (key, count) :: al`이면 읽을 셀이 있다. `strcmp`를 호출한 뒤 한 분기에서는
    `p->count`를 반환하는데, 이때 빈자리를 채워 리스트 전체를 복원하고 프레임을 되찾아야 한다.
    `listrep_traverse_step_example`과 비슷한 상황이다. 다른 분기에서는 지역 변수도 메모리도 바뀌지 않으며, `p`를 다음
    셀로 옮기는 단계도 그 예제와 비슷하다.
  - 루프가 끝나면 `p`는 널이고 빈자리는 빈 리스트가 채운다. `listrep_traverse_finish`가 이에 해당한다.
-/

end VC.Verif_hash

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib

variable {H : Type} {m : Memory H}

/-- 메모리의 한 부분에서 성립하는 함의는 프레임 `R`을 더해도 성립한다. -/
theorem sep_frame {P Q : Assertion H} (entails : Entails P Q) (R : Assertion H) :
    Entails (sep m P R) (sep m Q R) := by
  rintro h ⟨a, b, joined, hp, hr⟩
  exact ⟨a, b, joined, entails a hp, hr⟩

end VC.Verif_hash.Spatial

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap)
open VC.Verif_append1 (disjoint)

/-!
이제 모델에 관한 정리를 증명하자. `readTable`은 함수형 모델의 횟수를 32비트 값으로 반환한다. `scanBucket`은 재귀 함수이므로
루프 불변식 대신, 모든 시작 주소와 힙에 대해 버킷에 대한 귀납법으로 증명할 수 있는 `scanBucket`에 관한 명제가 필요하다.
-/

theorem body_get (key : Key) (contents : Contents) (table : List BucketImage)
    (noZero : (0 : UInt8) ∉ key) (rep : hashtable_rep contents table) :
    readTable key table = some (VC.Hashfun.hashtable_get key contents % VC.Hashfun.modulus) := by sorry

/-!
## 모델의 정확성: `incr_list`

```c
void incr_list (struct cell **r0, char *s) {
  struct cell *p, **r;
  for(r=r0; ; r=&p->next) {
    p = *r;
    if (!p) { *r = new_cell(s,1,NULL); return; }
    if (strcmp(p->key, s)==0) {p->count++; return;}
  }
}
```

앞에서 `get`을 다룰 때는 연결 리스트를 수정하지 않고 순회했다. 루프 불변식은
`listrep b p * (listrep b p -* listrep b0 p0)`와 같은 꼴이었다. 반면 `incr_list`는 연결 리스트를 수정하며, 끝에 새 원소를
삽입할 수도 있다. C 프로그램의 루프 변수 `struct cell **r`도 셀을 직접 가리키지 않고 리스트 셀 포인터가 저장된 위치를
가리킨다. 이를 분리 논리에서는 `listboxrep`로 나타낸다. 즉 `r`은 포인터 `p`를 담는 한 워드짜리 박스의 주소이고, `p`는
리스트를 가리킨다.

### 셀을 필드로 나누기

`r = &(p->next)`를 실행하면 `r`은 `struct cell` 구조체 내부의 `next` 필드를 가리킨다. 이 필드 하나를 따로 나타내기 위해
구조체를 네 항의 분리 논리곱으로 나눈다. 필드 `key`, 필드 `count`, 그 뒤의 패딩, 필드 `next`다. 구조체 `Fields`에는
필요한 정보를 모았다. 포인터의 크기, 주소에 저장된 포인터와 `unsigned int`에 관한 단언, 패딩, 그리고 주소가
`struct cell`에 알맞다는 조건 `compatible`이다. 이 조건은 뒤의 절에서 자세히 다룬다.
-/

end VC.Verif_hash

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib
open VC.Hashfun (Key Bucket Contents)

inductive PointerWidth where
  | bits32 | bits64
  deriving DecidableEq

def PointerWidth.bytes : PointerWidth → Nat
  | .bits32 => 4
  | .bits64 => 8

structure Fields (H : Type) where
  width : PointerWidth
  compatible : Nat → Prop
  ptrValue : Nat → Nat → Assertion H
  uintValue : Int → Nat → Assertion H
  padding : Nat → Nat → Assertion H

variable {H : Type} {m : Memory H} (F : Fields H)

/-!
`next` 필드 앞에는 포인터 하나, 4바이트 `unsigned int` 하나, 패딩이 있다. 포인터가 32비트이면 패딩이 없고 오프셋은
4 + 4 = 8이다. 포인터가 64비트이면 내용이 정의되지 않은 4바이트 패딩이 들어가 오프셋은 8 + 4 + 4 = 16이 된다. 어느 쪽이든
포인터 크기의 두 배다.
-/

def nextAddress (p : Nat) : Nat := p + 2 * F.width.bytes

def fieldAtNext (next p : Nat) : Assertion H :=
  fun h => F.compatible p ∧ F.ptrValue next (nextAddress F p) h

def splitCell (key : Nat) (count : Int) (next p : Nat) : Assertion H :=
  sep m (F.ptrValue key p) (sep m (F.uintValue count (p+F.width.bytes))
    (sep m (F.padding (p+F.width.bytes+4) (F.width.bytes-4)) (fieldAtNext F next p)))

/-!
항의 순서를 바꾸려면 분리 논리곱의 법칙이 필요하다. 실제 힙에서는 성립하지만 `Memory`에는 들어 있지 않으므로, 구조체로
모아 두고 필요한 곳에서 가정한다.
-/

structure SepLaws (m : Memory H) : Prop where
  assoc : ∀ P Q R : Assertion H, sep m (sep m P Q) R = sep m P (sep m Q R)
  comm : ∀ P Q : Assertion H, sep m P Q = sep m Q P
  unit : ∀ P : Assertion H, sep m P m.emp = P

theorem SepLaws.unitLeft (laws : SepLaws m) (P : Assertion H) : sep m m.emp P = P := by
  rw [laws.comm, laws.unit]

/-!
포인터가 32비트이면 패딩이 비어 있으므로, 셀은 세 필드의 분리 논리곱과 같다.
-/

theorem example_split_struct (laws : SepLaws m) (key next p : Nat) (count : Int)
    (w : F.width = .bits32) (noPadding : ∀ a, F.padding a 0 = m.emp) :
    splitCell (m := m) F key count next p =
      sep m (F.ptrValue key p) (sep m (F.uintValue count (p + 4)) (fieldAtNext F next p)) := by
  simp only [splitCell, w, PointerWidth.bytes, Nat.sub_self, noPadding, laws.unitLeft]

/-!
### 단언에 대한 매직 완드

다음은 추상 메모리에 대한 완드와 그 특징적인 성질이다. `P`가 `Q -* R`을 함의하는 것과 `P * Q`가 `R`을 함의하는 것은
동치다. 결론이 완드인 목표는 보통 이 동치를 이용해 증명한다.
-/

def wand (m : Memory H) (P Q : Assertion H) : Assertion H :=
  fun hole => ∀ filler whole, m.split hole filler whole → P filler → Q whole

theorem wand_sepcon_adjoint (P Q R : Assertion H) :
    Entails P (wand m Q R) ↔ Entails (sep m P Q) R := by
  constructor
  · rintro entails h ⟨a, b, joined, hp, hq⟩
    exact entails a hp b h joined hq
  · intro entails a hp b h joined hq
    exact entails h ⟨a, b, joined, hp, hq⟩

theorem modus_ponens_wand (P Q : Assertion H) : Entails (sep m (wand m P Q) P) Q :=
  (wand_sepcon_adjoint _ _ _).mp (fun _ h => h)

/-!
### 어떤 리스트든 받아들이는 빈자리

#### 연습문제: 별 3개, 표준 (listboxrep_traverse)

`listboxrep_traverse`는 루프 본문 끝의 상황을 나타낸다. 함의의 왼쪽을 보자. `r`은 `p`를 담는 한 워드짜리 칸을 가리킨다. 이
칸은 바로 앞 셀의 `next` 필드일 수도 있다. `p`가 가리키는 리스트 셀은 필드별로 나뉘어 `key`와 `count`가 보인다. `p`의
`next` 필드는 어디 있을까? 이 힙 조각에서는 의도적으로 그 필드를 기술하지 않았다.

오른쪽은 다음을 뜻한다. 주소 `&p->next`에서 `listboxrep`를 만족하며 수열 `dl`을 나타내는 힙 조각을 주면 두 조각을 합친 힙은
주소 `r`에서 `listboxrep`를 만족하고 수열 `(key, count) :: dl`을 나타낸다. 이 명제는 _어떤_ 수열 `dl`에 대해서도
성립한다. 따라서 프로그램은 `p->next`뿐 아니라 그 뒤에 나오는 어느 `next` 필드의 내용이든 수정할 수 있다.

가정 `CellLayout`은 셀을 보는 두 관점을 연결한다. 구조체 전체는 필드들의 분리 논리곱이고, 포인터 변수는 주소에 저장된
포인터이며, `malloc`으로 얻은 셀의 주소는 `compatible` 조건을 만족한다.
-/

structure CellLayout (m : Memory H) (L : Layouts H) (F : Fields H) : Prop where
  cell : ∀ kp count next p, L.cellAt kp count next p = splitCell (m := m) F kp count next p
  pointer : ∀ v a, L.pointerAt v a = F.ptrValue v a
  compatible : ∀ p, L.cell.fieldCompatible p → F.compatible p

/-!
힌트: `dl`을 도입한 다음 `wand_sepcon_adjoint`로 완드를 분리 논리곱으로 바꾸라. 증명을 진행하면 목표에 `L.cellAt`이 나온다.
`layout.cell`로 다시 쓰고 `splitCell`을 펼치면 필드가 보인다. 긴 분리 논리곱의 순서를 바꾸려면 `laws`로부터
`Std.Associative (sep m)`과 `Std.Commutative (sep m)`을 지역 인스턴스로 선언하라. 그러면 순서와 괄호만 다른 식 사이의
등식을 `ac_rfl`로 증명할 수 있다.
-/

theorem listboxrep_traverse (M : MallocFreeAPD m) (L : Layouts H) (laws : SepLaws m)
    (layout : CellLayout m L F) (p kp : Nat) (key : Key) (count : Int) (r : Nat) :
    Entails
      (sep m (L.cstring key kp)
        (sep m (mallocToken M (L.stringArray (key.length + 1)) kp)
          (sep m (F.ptrValue kp p)
            (sep m (F.uintValue (count % VC.Hashfun.modulus) (p + F.width.bytes))
              (sep m (F.padding (p + F.width.bytes + 4) (F.width.bytes - 4))
                (sep m (mallocToken M L.cell p) (L.pointerAt p r)))))))
      (fun h => ∀ dl : Bucket,
        wand m (listboxrep M L dl (nextAddress F p)) (listboxrep M L ((key, count) :: dl) r) h) := by
  sorry

/-!
32비트 환경에서는 패딩이 비어 있으므로, 이 환경에 맞게 특수화한 다음 `listboxrep_traverse`가 유용하다. 일반적인
보조정리에서 패딩을 단순화해 없애면 얻을 수 있다.
-/

theorem listboxrep_traverse32 (M : MallocFreeAPD m) (L : Layouts H) (laws : SepLaws m)
    (layout : CellLayout m L F) (w : F.width = .bits32)
    (noPadding : ∀ a, F.padding a 0 = m.emp)
    (p kp : Nat) (key : Key) (count : Int) (r : Nat) :
    Entails
      (sep m (L.cstring key kp)
        (sep m (mallocToken M (L.stringArray (key.length + 1)) kp)
          (sep m (F.ptrValue kp p)
            (sep m (F.uintValue (count % VC.Hashfun.modulus) (p + 4))
              (sep m (mallocToken M L.cell p) (L.pointerAt p r))))))
      (fun h => ∀ dl : Bucket,
        wand m (listboxrep M L dl (p + 8)) (listboxrep M L ((key, count) :: dl) r) h) := by
  have general := listboxrep_traverse F M L laws layout p kp key count r
  simpa only [nextAddress, w, PointerWidth.bytes, Nat.sub_self, noPadding, laws.unitLeft]
    using general

end VC.Verif_hash.Spatial

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap)
open VC.Verif_append1 (disjoint)

/-!
### 루프의 모델

`incrBucket`은 박스의 새 내용, 곧 첫 셀을 가리키는 포인터와 갱신된 노드들을 함께 반환한다. `fresh`는 새 셀이 필요할 때
`malloc`이 반환하는 주소다. 각 단계에서는 셋 중 하나가 일어난다. 셀을 만들거나, 현재 셀의 카운터를 늘리거나, 꼬리를
갱신하고 돌아온 포인터를 `next` 필드에 넣는다. C 코드는 리스트의 끝에서만 `next` 필드를 바꾸지만 모델은 매 단계에서 다시
써 넣는다. 셀이 추가되지 않았다면 그 값은 이전과 같다.
-/

/-- C의 이중 포인터가 가리키는 버킷의 첫 포인터와 노드 목록을 쌍으로 반환한다. -/
def incrBucket (key : Key) (fresh : Nat) (p : Nat) : Heap Cell → Option BucketImage
  | [] =>
    if p = 0 ∧ fresh ≠ 0 then some ⟨fresh,[⟨fresh,(key,1),0⟩]⟩ else none
  | n :: ns => do
    if p = 0 ∨ n.address ≠ p then none
    else if n.value.1 = key then
      let count := (n.value.2 + 1) % VC.Hashfun.modulus
      some ⟨p,{n with value := (key,count)} :: ns⟩
    else
      let updated ← incrBucket key fresh n.next ns
      some ⟨p,{n with next := updated.first} :: updated.nodes⟩

/-!
다음 두 예에서 버킷에는 주소 2000과 2100에 셀이 하나씩 있다. 첫 번째 호출은 두 번째 셀에서 키를 찾는다. 두 번째 호출은 키를
찾지 못해 주소 3000에 셀을 추가하고 연결한다.
-/

#eval (incrBucket [1] 3000 2000 [⟨2000,([2],5),2100⟩, ⟨2100,([1],7),0⟩]).map
  (·.nodes.map fun n => (n.address, n.value, n.next))
-- ==> some [(2000, ([2], 5), 2100), (2100, ([1], 8), 0)]

#eval (incrBucket [3] 3000 2000 [⟨2000,([2],5),2100⟩, ⟨2100,([1],7),0⟩]).map
  (·.nodes.map fun n => (n.address, n.value, n.next))
-- ==> some [(2000, ([2], 5), 2100), (2100, ([1], 7), 3000), (3000, ([3], 1), 0)]

/-!
#### 연습문제: 별 4개, 표준 (body_incr_list)

C 코드에 관한 증명에서는 매직 완드를 프레임으로 삼아 연결 리스트를 순회하면서 _갱신까지_ 한다. 자료구조를 수정하지 않았던
`get`의 경우보다 조금 더 복잡하다. 여전히 '빈자리가 있는 자료구조'와 '그 자리를 채울 구조'를 사용하지만, 이제 앞의 구조는
현재 그 자리에 있는 값뿐 아니라 _나중에_ 들어올 값도 받아들일 수 있어야 한다. `listboxrep_traverse`가 모든 `dl`에 대해
양화하는 이유가 여기에 있다.

모델에 관한 정리에서는 재귀가 완드의 자리를 대신한다. 힌트: 셀이 갱신된 꼬리 앞에 그대로 놓이려면 그 주소가 새 꼬리의
주소들과 달라야 한다. 아래 결론은 그 주소들에 관해 아무것도 말해 주지 않으므로 더 강한 명제를 귀납법으로 증명하라.
(결론에서는 카운터를 2^32를 법으로 비교하므로 가정 `bound`는 증명에 필요하지 않다. 저장된 카운터가 정수와도 같아지게 하는
조건이 `bound`다.)
-/

theorem body_incr_list (key : Key) (entries : Bucket) (img : BucketImage) (fresh : Nat)
    (rep : cellrep entries img.first img.nodes) (hz : (0 : UInt8) ∉ key)
    (hn : fresh ≠ 0) (unused : fresh ∉ img.nodes.map Node.address)
    (bound : VC.Hashfun.list_get key entries < (2^32 : Int)-1) :
    ∃ updated, incrBucket key fresh img.first img.nodes = some updated ∧
      cellrep (VC.Hashfun.list_incr key entries) updated.first updated.nodes := by sorry

end VC.Verif_hash

namespace VC.Verif_hash.Spatial

open VC.Spec_stdlib

variable {H : Type} (F : Fields H)

/-!
## field_compatible

구조체의 개별 필드나 배열의 개별 원소를 가리키는 주소를 어떻게 다루는지 살펴보자.

첫째, 메모리에 놓인 구조체는 `splitCell`과 `example_split_struct`에서 본 것처럼 각 필드를 분리 논리곱으로 결합한 것과
동치다. 배열에도 이와 비슷한 성질이 있다.

둘째, `p`에 있는 구조체의 필드는 그 필드의 주소에 저장된 값이다. 필드의 주소는 `p`에 바이트 단위 오프셋을 더한 것이며,
배열 원소의 주소도 마찬가지다. `next` 필드라면 다음과 같다.
-/

theorem example_field_at_data_at (p z : Nat) :
    fieldAtNext F z p = fun h => F.compatible p ∧ F.ptrValue z (nextAddress F p) h := rfl

/-!
따라서 `next` 필드가 있으면 계산한 주소에 포인터가 있다는 결론을 얻는다.
-/

theorem example_field_at_data_at' (p z : Nat) :
    Entails (fieldAtNext F z p) (F.ptrValue z (p+2*F.width.bytes)) :=
  fun _ h => h.2

/-!
그러나 그 역은 성립하지 않는다. 그 주소에 포인터가 있다고 해서 그것이 제대로 놓인 `struct cell`의 필드라는 보장은 없다. 다음은
어떤 주소도 `compatible` 조건을 만족하지 않는 반례다.
-/

theorem example_field_at_data_at'' :
    ∃ (F : Fields Unit) (p z : Nat),
      ¬ Entails (F.ptrValue z (p + 2 * F.width.bytes)) (fieldAtNext F z p) :=
  ⟨⟨.bits32, fun _ => False, fun _ _ _ => True, fun _ _ _ => True, fun _ _ _ => True⟩, 8, 0,
    fun entails => (entails () trivial).1⟩

/-!
다만 다음 전제를 하나 더 두면 증명할 수 있다.
-/

theorem example_field_at_data_at''' (p z : Nat) (hc : F.compatible p) :
    Entails (F.ptrValue z (p+2*F.width.bytes)) (fieldAtNext F z p) :=
  fun _ h => ⟨hc,h⟩

/-!
왜 그럴까? VST에서 필드의 주소는 구조체의 주소 `p`가 타입과 필드에 맞을 때만 정의되며, 그렇지 않으면 미정의 값이다. 우리
모델에서는 같은 요구 사항이 `fieldAtNext`의 첫 번째 조건이다. 그렇다면 맞는다는 것은 무엇을 뜻할까?

`p`가 주소이고 `t`가 C 타입이라고 하자. 주소 `p`에 `t` 타입 객체를 놓을 수 있을까? 항상 가능한 것은 아니다. 다음 조건을
모두 만족해야 한다.

  - `p`는 객체를 가리키는 포인터여야 한다. 널, 정수, 미정의 값은 허용하지 않는다.
  - `t`는 완전한 타입이어야 한다. 예를 들어 프로그램에 `struct foo *`가 나오고 그 내부를 보려면 `struct foo`의 정의가 있어야
    한다.
  - 표현할 수 있는 최대 주소에 도달하기 전까지 적어도 `sizeof(t)`바이트의 공간이 있어야 한다.
  - `t`의 각 하위 필드가 자기 타입의 정렬 요건을 만족하도록 `p`는 필요에 따라 2, 4, 8의 배수여야 한다.
  - 거기서 필드 경로 `path`를 따라가려면 먼저 `path`가 `t`에 실제로 존재하는 필드 경로여야 한다. 예를 들어
    `struct cell`에 `count`는 있지만 `s`라는 필드는 없다.

### 유효한 필드 경로

마지막 조건은 쉽게 모델링할 수 있다. 경로는 구조체 필드나 배열 원소를 하나씩 고르는 단계의 열이다. 이 작은 모델에서는
타입마다 필드의 정의가 들어 있으므로 모든 타입이 완전하다.

C에서는 배열의 _끝 바로 다음_을 가리키는 포인터가 필요할 때가 있다. 예를 들어 `struct cell *a[109]`에서 포인터 값
`&a[109]`를 구할 수 있다. 그 위치에 배열 원소는 없지만 주소를 계산하는 것은 허용된다. 이 경우를 다루려면 배열의 끝 바로
다음 위치까지 허용하는 변형이 필요하다. `legalPath`의 인수 `atEnd`는 경로의 마지막 단계에서 이를 허용한다.
-/

inductive CType where
  | uint
  | pointer
  | array (element : CType) (length : Nat)
  | struct (fields : List (String × CType))

inductive PathStep where
  | field (name : String)
  | index (i : Nat)

def legalPath (atEnd : Bool) : CType → List PathStep → Bool
  | _, [] => true
  | .struct fields, .field name :: rest =>
    match fields.lookup name with
    | some t => legalPath atEnd t rest
    | none => false
  | .array t n, .index i :: rest =>
    (decide (i < n) && legalPath atEnd t rest) || (atEnd && rest.isEmpty && i == n)
  | _, _ => false

/-- 읽거나 쓸 수 있는 필드. -/
abbrev legalNestedField (t : CType) (path : List PathStep) : Prop := legalPath false t path = true

/-- 주소를 구할 수 있는 필드. -/
abbrev legalNestedField0 (t : CType) (path : List PathStep) : Prop := legalPath true t path = true

def tcell : CType := .struct [("key", .pointer), ("count", .uint), ("next", .pointer)]
def tbuckets : CType := .array .pointer 109
def thashtable : CType := .struct [("buckets", tbuckets)]

/-!
`count`는 `struct cell`의 필드이고 `s`는 아니다. `struct cell *a[109]`에서 첨자 0과 108은 유효하고 109는 유효하지 않다.
-/

example : legalNestedField tcell [.field "count"] := by decide
example : ¬ legalNestedField tcell [.field "s"] := by decide
example : legalNestedField tbuckets [.index 0] := by decide
example : legalNestedField tbuckets [.index 108] := by decide
example : ¬ legalNestedField tbuckets [.index 109] := by decide

/-!
같은 배열에서 주소를 구할 수 있는 첨자는 109까지이며, 110은 해당하지 않는다.
-/

example : legalNestedField0 tbuckets [.index 108] := by decide
example : legalNestedField0 tbuckets [.index 109] := by decide
example : ¬ legalNestedField0 tbuckets [.index 110] := by decide

/-!
읽을 수 있는 필드라면 주소도 구할 수 있다.
-/

theorem legal_addressable (t : CType) (path : List PathStep) (legal : legalNestedField t path) :
    legalNestedField0 t path := by
  unfold legalNestedField legalNestedField0 at *
  fun_induction legalPath false t path <;> simp_all [legalPath]

/-!
이 두 가지 개념, 곧 읽거나 쓸 수 있는 필드를 나타내는 `legalNestedField`와 주소를 구할 수 있는 필드를 나타내는
`legalNestedField0`에서 각각 `fieldCompatible`과 `fieldCompatible0`을 얻는다. 타입의 크기와 정렬, 주소 공간의 한계는
기계마다 다르므로 매개변수로 둔다.
-/

structure Placement where
  size : Nat
  alignment : Nat
  limit : Nat

def fieldCompatible (pl : Placement) (t : CType) (path : List PathStep) (p : Nat) : Prop :=
  p ≠ 0 ∧ p + pl.size ≤ pl.limit ∧ pl.alignment ∣ p ∧ legalNestedField t path

def fieldCompatible0 (pl : Placement) (t : CType) (path : List PathStep) (p : Nat) : Prop :=
  p ≠ 0 ∧ p + pl.size ≤ pl.limit ∧ pl.alignment ∣ p ∧ legalNestedField0 t path

theorem fieldCompatible_addressable (pl : Placement) (t : CType) (path : List PathStep) (p : Nat)
    (h : fieldCompatible pl t path p) : fieldCompatible0 pl t path p :=
  ⟨h.1, h.2.1, h.2.2.1, legal_addressable t path h.2.2.2⟩

/-!
### field_compatible은 어디서 얻는가?

가정 `F.compatible p`가 있으면 `example_field_at_data_at'''`를 적용할 수 있다. 이 가정은 어떻게 얻을까? 이미 소유한
메모리에서 얻는다. 구조체나 그 필드 하나, 또는 구조체의 malloc 토큰을 소유하면 그 주소가 조건을 만족한다는 것을 안다. 우리
단언에서는 `fieldAtNext`와 `mallocToken`의 첫 번째 조건이 그것이며, `listboxrep_traverse`에서는 셀의 토큰으로부터
`CellLayout.compatible`을 거쳐 얻는다. 그러니 단언의 일부를 내주기 전에 나중에 필요할 주소에 관한 사실을 먼저 꺼내 두라.

## 모델의 정확성: `incr`

```c
void incr_list (struct cell **r0, char *s);

void incr (struct hashtable *table, char *s) {
  unsigned int h = hash(s);
  unsigned int b = h % N;
  incr_list (& table->buckets[b], s);
}
```

여기서 어려운 부분은 함수 인수 `& table->buckets[b]`다. `incr_list`의 사전조건에는 셀 포인터를 가리키는 포인터 하나만
필요하지만, 현재 가지고 있는 것은 셀 포인터 109개가 들어 있는 배열 전체다.

출발점은 `table`이다. 이 포인터가 가리키는 구조체에는 필드가 하나 있고 그 필드가 원소 109개의 배열이다. `incr_list`를
호출하려면 이 자료구조를 다음 두 부분으로 나누어야 한다.

  - `table->buckets+b`에서 시작하는 원소 한 개짜리 배열.
  - 나머지 자료구조 전체. 배열의 `0..b-1`과 `b+1..108` 구간이 여기에 해당하며, `struct hashtable`에 다른 필드가 있었다면 그
    필드들도 포함된다.

### 배열 칸의 주소

기계는 이 인수를 `table`에 `b`와 포인터 크기의 곱을 더해 계산한다. 증명에서는 이를 구조체의 오프셋 0에 있는 필드 `buckets`의
주소에 이어 배열의 `b`번째 원소의 주소를 구한 것으로 표현하려 한다. 오프셋이 0이므로 테이블은 같은 주소에 있는 포인터 `N`개의
배열이기도 하다. 인덱스의 타입은 `Fin N`이며, 범위 안에 있다는 증명이 함께 들어 있다. 다음 보조정리는 산술에 관한 것일
뿐이다. C의 주소에 대해서는 앞에서 살펴본 것처럼 `table`과 `table->buckets`가 `compatible` 조건을 만족한다는 것도 알아야
한다.
-/

theorem body_incr_field_address_lemma (table : Nat) (i : Fin VC.Hashfun.N) :
    table + F.width.bytes * i.val = (table + 0) + i.val * F.width.bytes := by
  simp [Nat.mul_comm]

end VC.Verif_hash.Spatial

namespace VC.Verif_hash

open VC.Hashfun (Key Contents Bucket)
open VC.Verif_reverse (Node Heap)

/-!
### 빈자리가 있는 배열

배열은 다음 두 부분으로 나눌 수 있다.

  1. 인덱스 `lo`부터 `hi-1`까지의 구간.
  2. 그 구간을 제외한 나머지 전체.

둘째 부분은 빈자리가 있는 배열이다. 호출하는 함수가 그 구간을 바꿀 수 있으므로, 리스트에서와 마찬가지로 빈자리는 _어떤_ 새
구간이든 받아들여야 한다. 배열의 값만 보면, `arrayWithHole`은 빈자리를 `filler`로 채웠을 때 얻는 배열이다. 원래 구간을
되돌려 놓으면 원래 배열이 되고, 크기가 1인 빈자리를 채우는 것은 `List.set`과 같다.
-/

def arrayWithHole (lo hi : Nat) (xs filler : List α) : List α := xs.take lo ++ filler ++ xs.drop hi

theorem wand_slice_array (lo hi : Nat) (xs : List α) (h : lo ≤ hi) :
    arrayWithHole lo hi xs ((xs.drop lo).take (hi - lo)) = xs := by
  have rest : (xs.drop lo).drop (hi - lo) = xs.drop hi := by
    rw [List.drop_drop]
    congr 1
    omega
  rw [arrayWithHole, ← rest, List.append_assoc, List.take_append_drop, List.take_append_drop]

theorem arrayWithHole_singleton (i : Nat) (xs : List α) (x : α) (h : i < xs.length) :
    arrayWithHole i (i + 1) xs [x] = xs.set i x := by
  rw [arrayWithHole, List.set_eq_take_append_cons_drop, ite_eq_left h]
  simp

/-!
### 모델

`incrTable`은 키를 해시하고 배열의 칸을 읽어 `incrBucket`을 실행한 다음, 결과를 다시 저장한다.
-/

def incrTable (key : Key) (fresh : Nat) (tab : List BucketImage) : Option (List BucketImage) := do
  let i := VC.Hashfun.bucketIndex key VC.Hashfun.N
  let img ← tab[i]?
  let updated ← incrBucket key fresh img.first img.nodes
  return tab.set i updated

/-!
모델 전체를 실행해 볼 수 있다. "the", "cat", 다시 "the"를 센 다음 세 단어를 조회한다. "the"의 셀은 이미 있으므로 세 번째
주소는 쓰이지 않는다.
-/

def countThree : Option (List BucketImage) := do
  let t ← incrTable (VC.Verif_strlib.string_to_list_byte "the") 1000 newTable
  let t ← incrTable (VC.Verif_strlib.string_to_list_byte "cat") 2000 t
  incrTable (VC.Verif_strlib.string_to_list_byte "the") 3000 t

#eval ["the", "cat", "dog"].map fun w =>
  countThree.bind (readTable (VC.Verif_strlib.string_to_list_byte w))
-- ==> [some 2, some 1, some 0]

/-!
#### 연습문제: 별 4개, 표준 (body_incr)

C 코드에 관한 증명은 다음과 같이 진행한다. 처음 두 문장을 지난 뒤 `get`에서처럼 인덱스가 `N`보다 작고 테이블에 칸이 `N`개
있다는 사실을 가정에 추가한다. 테이블을 포인터의 배열로 본다. 그 배열을 `b`번째 칸과 빈자리가 있는 배열로 나누고, 버킷들은
`iter_sepcon_split3`로 나눈다. 그 칸과 거기에 연결된 버킷을 합치면 바로 `incr_list`에 필요한 `listboxrep`가 되고, 나머지는
모두 호출의 프레임이 된다. 호출이 끝나면 새 포인터로 빈자리를 채우고 새 버킷을 다른 버킷들과 다시 합친다.

모델에 관한 정리에는 `List.getElem?_eq_getElem`, `List.set_eq_take_append_cons_drop`, `List.flatMap_append`,
`List.nodup_append`가 유용하다. 양쪽에서 같은 위치의 칸을 함께 갱신해도 `bucketsRep`가 보존된다는 사실이 필요하다. 같은 주소를
두 번 쓰지 않는다는 조건을 보이려면 `body_incr_list`에서와 같은 주소에 관한 정보도 필요하다.
-/

theorem body_incr (key : Key) (contents : Contents) (tab : List BucketImage) (fresh : Nat)
    (rep : hashtable_rep contents tab) (hz : (0 : UInt8) ∉ key) (hn : fresh ≠ 0)
    (unused : fresh ∉ tab.flatMap (fun img => img.nodes.map Node.address))
    (bound : VC.Hashfun.hashtable_get key contents < (2^32 : Int)-1) :
    ∃ updated, incrTable key fresh tab = some updated ∧
      hashtable_rep (VC.Hashfun.hashtable_incr key contents) updated := by sorry

/-!
## 두 층 합치기

이 장의 정리들은 주소가 있는 모델이 함수형 모델의 결과를 나타낸다는 것이고, `ch08_Hashfun`의 정리들은 함수형 모델이 카운터
테이블이라는 것이다. 둘을 합치면 결론에 버킷도 해시도 나오지 않는 명제를 얻는다. 키의 횟수를 늘린 뒤 같은 키를 읽으면
이전보다 1만큼 큰 값이 32비트 값으로 나온다.
-/

theorem read_after_incr (key : Key) (contents : Contents) (tab : List BucketImage) (fresh : Nat)
    (inv : VC.Hashfun.hashtable_invariant contents)
    (rep : hashtable_rep contents tab) (hz : (0 : UInt8) ∉ key) (hn : fresh ≠ 0)
    (unused : fresh ∉ tab.flatMap (fun img => img.nodes.map Node.address))
    (bound : VC.Hashfun.hashtable_get key contents < (2^32 : Int)-1) :
    ∃ updated, incrTable key fresh tab = some updated ∧
      readTable key updated =
        some ((1 + VC.Hashfun.hashtable_get key contents) % VC.Hashfun.modulus) := by
  obtain ⟨updated, run, rep'⟩ := body_incr key contents tab fresh rep hz hn unused bound
  refine ⟨updated, run, ?_⟩
  rw [body_get key _ updated hz rep']
  exact congrArg (fun n => some (n % VC.Hashfun.modulus))
    (VC.Hashfun.intHashTable.gss key ⟨contents, inv⟩)

/-!
이 증명은 연습문제인 `body_incr`, `body_get`, `intHashTable.gss`를 사용한다. 이들을 다 풀기 전까지 `read_after_incr`는
`sorryAx`에 의존한다. `#print axioms read_after_incr`로 확인할 수 있다.

연습문제를 모두 풀더라도 이 결과는 Lean 함수 `incrTable`과 `readTable`에 관한 것이다. `hash.c`에 관해 같은 명제를 얻으려면
원서에서처럼 C의 형식 의미론과 그 의미론에 대해 건전한 프로그램 논리가 필요하다.
-/

end VC.Verif_hash
