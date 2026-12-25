import Std
import SoftwareFoundation.«03_VFA».ch13_Priqueue

/-!
# 이항 큐

이항 큐를 이용해 효율적으로 병합할 수 있는 우선순위 큐를 구현하고 정확성을 증명한다.

`empty`는 상수 시간, `insert`, `delete_max`, `merge`는 로그 시간에 실행된다. 단, 단항으로 정의된 `Nat`의 비교
자체에는 선형 시간이 걸린다. 이를 어떻게 해결할 수 있는지는 `Extract` 장을 참고하라.

## 필수 읽을거리

  - Andrew W. Appel, Binomial Queues <https://www.cs.princeton.edu/~appel/Binom.pdf>, 2016년.
  - Robert Sedgewick, Binomial Queues <https://www.cs.princeton.edu/~appel/BQ.pdf>, _Algorithms 3rd Edition in
    Java, Parts 1-4: Fundamentals, Data Structures, Sorting, and Searching_ 9.7절, Addison-Wesley, 2002년.
-/

namespace VFA.Binom

/-!
## 프로그램

이항 큐로 구현한 우선순위 큐는 트리들의 리스트다. 리스트의 `i`번째 원소는 `leaf`이거나 노드가 정확히 `2^i`개인
2의 거듭제곱 크기의 힙이다.

앞에서 소개한 Sedgewick의 글을 읽었다면 프로그램의 구조가 이해될 것이다. 읽지 않았다면 다소 낯설 수 있다.
-/

inductive Tree
  | node (key : Nat) (child sibling : Tree)
  | leaf
  deriving DecidableEq, Repr

abbrev Priqueue := List Tree
def empty : Priqueue := []

/-!
`smash`는 크기가 같은 2의 거듭제곱 크기 힙 두 개를 합쳐 크기가 두 배인 힙 하나를 만든다. 마지막 경우에 반환하는
트리는 아무 의미가 없는 임의의 값이다. 이 함수는 비어 있지 않고 형태가 올바른 힙에만 호출한다.
-/

def smash : Tree → Tree → Tree
  | .node x t .leaf, .node y u .leaf =>
    if x > y then .node x (.node y u t) .leaf else .node y (.node x t u) .leaf
  | _, _ => .leaf

/-!
큐는 `i`번째 비트로 크기가 `2^i`인 트리가 있는지를 나타내는 이진수와 비슷하다. `carry q t`는 이진수에 1을 더하듯
트리 `t`를 `q`에 더하며, 올림이 일어나는 자리에서 두 트리를 합친다. 원소를 넣는 일은 노드가 하나인 트리를 더하는
것이다.
-/

def carry : Priqueue → Tree → Priqueue
  | [], .leaf => []
  | [], t => [t]
  | .leaf :: q, t => t :: q
  | u :: q, .leaf => u :: q
  | u :: q, t => .leaf :: carry q (smash t u)

def insert (x : Nat) (q : Priqueue) := carry q (.node x .leaf .leaf)

def insertionExample : Priqueue :=
  [3,1,4,1,5,9,2,3,5].foldl (fun q x => insert x q) empty

#eval insertionExample
-- ==> [node 5 leaf leaf,
--      leaf,
--      leaf,
--      node 9
--        (node 4 (node 3 (node 1 leaf leaf) (node 1 leaf leaf))
--                (node 3 (node 2 leaf leaf) (node 5 leaf leaf)))
--        leaf]
-- (Lean은 `VFA.Binom.Tree.node` 같은 전체 이름을 출력한다.)

/-!
원소 아홉 개는 9를 이진수로 쓴 1001에 맞춰 크기가 1인 트리와 8인 트리에 나뉘어 저장된다.

`join p q c`는 이진수의 덧셈처럼 두 큐를 더한다. `c`는 앞자리에서 넘어온 올림이다.
-/

def join : Priqueue → Priqueue → Tree → Priqueue
  | [], q, c => carry q c
  | p, [], c => carry p c
  | .leaf :: p, .leaf :: q, c => c :: join p q .leaf
  | .leaf :: p, b :: q, .leaf => b :: join p q .leaf
  | .leaf :: p, b :: q, c => .leaf :: join p q (smash c b)
  | a :: p, .leaf :: q, .leaf => a :: join p q .leaf
  | a :: p, .leaf :: q, c => .leaf :: join p q (smash c a)
  | a :: p, b :: q, c => c :: join p q (smash a b)

/-!
2의 거듭제곱 크기의 힙에서 루트를 떼면 크기가 `2^(n-1)`, ..., 2, 1인 힙들이 사슬처럼 남는다. `unzip`은 이 사슬을 작은
힙부터 나열한 큐로 바꾼다. 순서를 뒤집어 리스트를 만들기 위해 컨티뉴에이션 `cont`를 쓴다. `heap_delete_max`에서
트리가 비었거나 올바른 형태가 아닐 때 반환하는 `[]`는 임의의 값이다.
-/

def unzip : Tree → (Priqueue → Priqueue) → Priqueue
  | .leaf, cont => cont []
  | .node x child sibling, cont => unzip sibling (fun q => .node x child .leaf :: cont q)

def heap_delete_max : Tree → Priqueue
  | .node _ child .leaf => unzip child id
  | _ => []

/-!
큐 전체의 최댓값은 루트들의 최댓값이다.
-/

def find_max' (current : Nat) : Priqueue → Nat
  | [] => current
  | .leaf :: q => find_max' current q
  | .node k _ _ :: q => find_max' (max k current) q

def find_max : Priqueue → Option Nat
  | [] => none
  | .leaf :: q => find_max q
  | .node k _ _ :: q => some (find_max' k q)

/-!
`delete_max_aux m p`는 루트가 `m`인 트리를 찾는다. 그 트리를 뺀 큐와, 그 트리의 나머지로 만든 큐를 함께 돌려주면
`delete_max`가 둘을 합친다. `delete_max_aux`의 마지막 경우에 돌려주는 값도 임의의 값이다.
-/

def delete_max_aux (m : Nat) : Priqueue → Priqueue × Priqueue
  | .leaf :: q =>
    let (a,b) := delete_max_aux m q
    (.leaf :: a,b)
  | .node x t .leaf :: q =>
    if m > x then
      let (a,b) := delete_max_aux m q
      (.node x t .leaf :: a,b)
    else (.leaf :: q, heap_delete_max (.node x t .leaf))
  | _ => ([],[])

def delete_max (q : Priqueue) : Option (Nat × Priqueue) := do
  let m ← find_max q
  let (a,b) := delete_max_aux m q
  return (m, join a b .leaf)

def merge (p q : Priqueue) := join p q .leaf

#eval (delete_max insertionExample).map Prod.fst
-- ==> some 9

/-!
## 자료구조의 성질을 나타내는 술어

`pow2heap' n m t`는 `t`가 깊이 `n`인 완전 이진 트리이고 2의 거듭제곱 크기의 힙에 필요한 순서를 지킨다는 뜻이다. 루트에서
오른쪽 자식만 따라가며 만나는 키는 모두 `m` 이하이고, 각 노드의 왼쪽 부분 트리에 있는 키는 모두 그 노드의 키
이하다. 따라서 `t`의 모든 키는 `m` 이하다.
-/

def pow2heap' : Nat → Nat → Tree → Prop
  | 0, _, .leaf => True
  | n+1, m, .node k l r => k ≤ m ∧ pow2heap' n k l ∧ pow2heap' n m r
  | _, _, _ => False

/-!
`pow2heap n t`는 `t`가 깊이 `n`인 2의 거듭제곱 크기의 힙이라는 뜻이다.
-/

def pow2heap (n : Nat) : Tree → Prop
  | .node k t .leaf => pow2heap' n k t
  | _ => False

/-!
`priq' i l`은 `l`이 이항 힙에서 앞 원소 `i`개를 제외한 나머지 리스트라는 뜻이다.
-/

def priq' (i : Nat) : Priqueue → Prop
  | [] => True
  | t :: ts => (t = .leaf ∨ pow2heap i t) ∧ priq' (i+1) ts

/-!
`priq q`는 `q`가 이항 힙이라는 뜻이다.
-/

def priq := priq' 0

/-!
## 알고리즘의 정확성 증명

### 각 함수가 표현 불변식을 보존함을 보이기

여기서 표현 불변식은 `priq`이거나 그와 밀접하게 관련된 `pow2heap`이다.

### 연습문제: 별 1개, 표준 (empty_priq)

이 증명은 이미 채워져 있다. `priq empty`를 펼치면 `True`다.
-/

theorem empty_priq : priq empty := True.intro

/-!
### 연습문제: 별 2개, 표준 (smash_valid)
-/

theorem smash_valid (n : Nat) (t u : Tree) :
    pow2heap n t → pow2heap n u → pow2heap (n+1) (smash t u) := by sorry

/-!
### 연습문제: 별 3개, 표준 (carry_valid)
-/

theorem carry_valid (n : Nat) (q : Priqueue) (t : Tree) :
    priq' n q → (t = .leaf ∨ pow2heap n t) → priq' n (carry q t) := by sorry

/-!
### 연습문제: 별 2개, 표준, 선택 (insert_valid)
-/

theorem insert_priq (x : Nat) (q : Priqueue) : priq q → priq (insert x q) := by sorry

/-!
### 연습문제: 별 3개, 표준, 선택 (join_valid)

증명은 조금 길지만 각 단계는 어렵지 않다. `induction`은 맨 처음에 한 번만 쓰면 된다. (재귀 호출에서 `q`, `c`, `n`이
바뀌므로 이들을 일반화한다.)
-/

theorem join_valid (p q : Priqueue) (c : Tree) (n : Nat) : priq' n p → priq' n q →
    (c = .leaf ∨ pow2heap n c) → priq' n (join p q c) := by sorry

/-!
`merge`는 들어오는 올림이 없는 `join`이므로 여기에서 `merge`가 불변식을 보존한다는 사실이 나온다.
-/

theorem merge_priq (p q : Priqueue) : priq p → priq q → priq (merge p q) := fun hp hq => join_valid p q .leaf 0 hp hq (Or.inl rfl)

/-!
### 연습문제: 별 5개, 표준, 선택 (delete_max_Some_priq)
-/

theorem delete_max_Some_priq (p q : Priqueue) (k : Nat) :
    priq p → delete_max p = some (k,q) → priq q := by sorry

/-!
### 추상화 관계

`TreeElems t l`은 중복 횟수까지 고려했을 때 트리 `t`의 키와 리스트 `l`의 원소가 같다는 뜻이다.
-/

inductive TreeElems : Tree → List Nat → Prop where
  | leaf : TreeElems .leaf []
  | node {v : Nat} {l r : Tree} {bl br b : List Nat} :
    TreeElems l bl → TreeElems r br → b.Perm (v :: (bl ++ br)) → TreeElems (.node v l r) b

/-!
### 연습문제: 별 3개, 표준 (priqueue_elems)

`TreeElems`처럼 귀납적으로 관계를 정의해 우선순위 큐를 그 원소 전체를 담은 리스트에 대응시켜라. 아래의 `def`를 통째로
`inductive PriqueueElems : Priqueue → List Nat → Prop where`로 바꾸고 생성자를 직접 적는다.

`TreeElems`의 정의에서 `Tree`는 키를 특정 순서로 나열한 리스트 하나뿐 아니라 키의 모든 순열과 관계를 맺는다.
`PriqueueElems`에서도 같은 방식으로 모든 순열을 허용하라.
-/

def PriqueueElems : Priqueue → List Nat → Prop := by sorry
abbrev Abs := PriqueueElems

/-!
### 추상화 관계의 기본 성질 확인하기

### 연습문제: 별 2개, 표준 (tree_elems_ext)

`TreeElems` 관계의 외연성 정리다.
-/

theorem tree_elems_ext (t : Tree) (a b : List Nat) :
    a.Perm b → TreeElems t a → TreeElems t b := by sorry

/-!
### 연습문제: 별 2개, 표준 (tree_perm)
-/

theorem tree_perm (t : Tree) (a b : List Nat) :
    TreeElems t a → TreeElems t b → a.Perm b := by sorry

/-!
### 연습문제: 별 2개, 표준 (priqueue_elems_ext)

`tree_elems_ext`의 증명을 거의 그대로 옮겨 몇 군데만 바꾸면 `priqueue_elems_ext`도 증명할 수 있다.
-/

theorem priqueue_elems_ext (q : Priqueue) (a b : List Nat) :
    a.Perm b → PriqueueElems q a → PriqueueElems q b := by sorry

/-!
### 연습문제: 별 2개, 표준 (abs_perm)
-/

theorem abs_perm (p : Priqueue) (a b : List Nat) :
    priq p → Abs p a → Abs p b → a.Perm b := by sorry

/-!
### 연습문제: 별 2개, 표준 (can_relate)
-/

theorem tree_can_relate (t : Tree) : ∃ a, TreeElems t a := by sorry
theorem can_relate (p : Priqueue) : priq p → ∃ a, Abs p a := by sorry

/-!
### 각 함수가 추상화 관계를 보존함을 보이기

### 연습문제: 별 1개, 표준 (empty_relate)
-/

theorem empty_relate : Abs empty [] := by sorry

/-!
### 연습문제: 별 3개, 표준 (smash_elems)

이 증명은 꽤 길다.
-/

theorem smash_elems (n : Nat) (t u : Tree) (a b : List Nat) :
    pow2heap n t → pow2heap n u → TreeElems t a → TreeElems u b →
    TreeElems (smash t u) (a ++ b) := by sorry

/-!
### 선택 연습문제

몇몇 증명은 꽤 길지만 특별히 까다롭지는 않다.

### 연습문제: 별 4개, 표준, 선택 (carry_elems)
-/

theorem carry_elems (n : Nat) (q : Priqueue) (t : Tree) (a b : List Nat) :
    priq' n q → (t = .leaf ∨ pow2heap n t) → Abs q a → TreeElems t b →
    Abs (carry q t) (a ++ b) := by sorry

/-!
### 연습문제: 별 2개, 표준, 선택 (insert_elems)
-/

theorem insert_relate (q : Priqueue) (a : List Nat) (k : Nat) :
    priq q → Abs q a → Abs (insert k q) (k :: a) := by sorry

/-!
### 연습문제: 별 4개, 표준, 선택 (join_elems)
-/

theorem join_elems (p q : Priqueue) (c : Tree) (n : Nat) (pe qe ce : List Nat) :
    priq' n p → priq' n q → (c = .leaf ∨ pow2heap n c) →
    Abs p pe → Abs q qe → TreeElems c ce → Abs (join p q c) (ce ++ pe ++ qe) := by sorry

/-!
### 연습문제: 별 2개, 표준, 선택 (merge_relate)
-/

theorem merge_relate (p q : Priqueue) (pl ql al : List Nat) :
    priq p → priq q → Abs p pl → Abs q ql → Abs (merge p q) al → al.Perm (pl ++ ql) := by sorry

/-!
### 연습문제: 별 5개, 표준, 선택 (delete_max_None_relate)
-/

theorem delete_max_None_relate (p : Priqueue) : priq p → (Abs p [] ↔ delete_max p = none) := by sorry

/-!
### 연습문제: 별 5개, 표준, 선택 (delete_max_Some_relate)
-/

theorem delete_max_Some_relate (p q : Priqueue) (k : Nat) (pl ql : List Nat) :
    priq p → Abs p pl → delete_max p = some (k,q) → Abs q ql →
    pl.Perm (k :: ql) ∧ ∀ x ∈ ql, x ≤ k := by sorry

/-!
다음 정의로 끝이다. 이 정의는 `Priqueue` 장의 인터페이스인 `QueueSpec`의 필드를 모두 채운다. 여기에 쓰인 연습문제를
모두 풀고 나면 이 값은 이항 큐가 병합 가능한 우선순위 큐를 올바르게 구현한다는 사실을 보여 준다. `sorry`가 남아
있는지는 `#print axioms binomQueue`로 확인할 수 있다.
-/

def binomQueue : VFA.Priqueue.QueueSpec Priqueue where
  empty := empty
  insert := insert
  delete_max := delete_max
  merge := merge
  priq := priq
  Abs := Abs
  can_relate := can_relate
  abs_perm := abs_perm
  empty_priq := empty_priq
  empty_relate := empty_relate
  insert_priq := insert_priq
  insert_relate := insert_relate
  delete_none := delete_max_None_relate
  delete_some := fun p k q => delete_max_Some_priq p q k
  delete_relate := fun p k q => delete_max_Some_relate p q k
  merge_priq := merge_priq
  merge_relate := merge_relate

/-!
## 성능 측정

### 연습문제: 별 5개, 표준, 선택 (binom_measurement)

`Extract`에서 본 방식으로 프로그램을 수정해 기계 정수를 키로 사용하라. 증명까지 바꿀 필요는 없다. 무작위 입력으로 큐를
실행하는 Lean 프로그램을 작성하고(`IO.rand`로 난수를 만들고 `IO.monoNanosNow`로 시각을 읽는다), `Priqueue`의 구현도
기계 정수를 사용하도록 바꾼 뒤 실행 시간을 비교하라.
-/

end VFA.Binom
