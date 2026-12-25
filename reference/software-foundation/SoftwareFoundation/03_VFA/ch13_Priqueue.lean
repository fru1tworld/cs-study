import Std

/-!
# 우선순위 큐

우선순위 큐는 다음 연산을 제공하는 추상 자료형이다.

  - `empty : Priqueue`
  - `insert : Nat → Priqueue → Priqueue`
  - `delete_max : Priqueue → Option (Nat × Priqueue)`

핵심은 우선순위가 가장 높은 원소를 찾아 꺼낼 수 있다는 데 있다. 우선순위 큐는 다음과 같은 곳에 쓰인다.

  - 이산 사건 시뮬레이션에서는 예정 시각이 가장 이른 사건을 먼저 처리한다. 사건 하나를 처리하면 이후 시점에 새
    사건이 예약될 수 있다.
  - 정렬에서는 힙 정렬이 원소를 모두 우선순위 큐에 넣었다가 하나씩 꺼낸다.
  - 계산 기하에서는 볼록 껍질을 구하는 알고리즘 등에 우선순위 큐가 쓰인다.
  - 그래프에서는 최단 경로를 찾는 다익스트라 알고리즘이 우선순위 큐를 사용한다.

여기서는 두 큐를 병합할 수 있는 우선순위 큐를 다룬다. 이를 위해 다음 연산을 하나 추가한다.

  - `merge : Priqueue → Priqueue → Priqueue`

우선순위 큐를 구현하는 전통적인 자료구조는 힙이다. 최대 힙은 각 노드의 키가 그 아래 모든 노드의 키보다 큰 균형
이진 트리다. 힙에서 `empty`는 상수 시간, `insert`와 `delete_max`는 로그 시간이 걸린다. 한 큐의 원소를 모두 꺼내
다른 큐에 넣는 방식의 `merge`에는 N log N 시간이 걸린다.

레드블랙 트리 같은 균형 이진 탐색 트리로도 우선순위 큐를 구현할 수 있다. 이때도 `empty`는 상수 시간, `insert`와
`delete_max`는 로그 시간이 걸린다. 한 큐의 모든 원소를 다른 큐에 넣어 병합하면 `merge`에는 N log N 시간이 걸린다.

`Binom` 장에서는 `empty`가 상수 시간이고 `insert`, `delete_max`, `merge` 모두 로그 시간인 알고리즘을 살펴본다.

이번 장에서는 정렬되지 않은 리스트를 써서 더 단순하지만 느린 구현을 만든다. 각 연산의 실행 시간은 다음과 같다.

  - `empty`는 상수 시간이다.
  - `insert`는 상수 시간이다.
  - `delete_max`는 선형 시간이다.
  - `merge`는 선형 시간이다.
-/

namespace VFA.Priqueue

/-!
## 인터페이스

다음 구조체는 자연수를 키로 쓰는 우선순위 큐의 올바른 구현이 무엇인지 말한다. 앞쪽 필드는 연산이다. 그다음은
구현하는 쪽에서 정하는 두 술어로, `priq`는 표현 불변식이고 `Abs`는 큐를 그 원소의 리스트와 잇는 추상화 관계다.
나머지 필드는 명제다. `QueueSpec Q` 타입의 값을 만들려면 이 명제들의 증명을 하나하나 제공해야 한다.

논리적 정의인 단항 표현의 `Nat`에서는 비교에 수의 값에 비례하는 시간이 걸린다. 하지만 `Extract` 장에서 비교가
효율적인 키 타입으로 알고리즘을 정의하는 방법을 이미 보았다. 이번 장과 `Binom` 장에서는 개별 비교 비용은 따로
고려하지 않는다.
-/

structure QueueSpec (Q : Type) where
  empty : Q
  insert : Nat → Q → Q
  delete_max : Q → Option (Nat × Q)
  merge : Q → Q → Q
  priq : Q → Prop
  Abs : Q → List Nat → Prop
  can_relate : ∀ p, priq p → ∃ xs, Abs p xs
  abs_perm : ∀ p xs ys, priq p → Abs p xs → Abs p ys → xs.Perm ys
  empty_priq : priq empty
  empty_relate : Abs empty []
  insert_priq : ∀ k p, priq p → priq (insert k p)
  insert_relate : ∀ p xs k, priq p → Abs p xs → Abs (insert k p) (k :: xs)
  delete_none : ∀ p, priq p → (Abs p [] ↔ delete_max p = none)
  delete_some : ∀ p k q, priq p → delete_max p = some (k,q) → priq q
  delete_relate : ∀ p k q xs ys, priq p → Abs p xs → delete_max p = some (k,q) →
    Abs q ys → xs.Perm (k :: ys) ∧ ∀ j ∈ ys, j ≤ k
  merge_priq : ∀ p q, priq p → priq q → priq (merge p q)
  merge_relate : ∀ p q xs ys zs, priq p → priq q → Abs p xs → Abs q ys →
    Abs (merge p q) zs → zs.Perm (xs ++ ys)

/-!
이 명세가 의도한 동작을 담았는지 잠시 살펴보자. 명세가 잘못되면 그 명세를 만족한다는 '정확성' 증명도 별 도움이
되지 않는다.

## 구현

이제 각 연산과 술어의 정의를 제공하고 각 명제를 정리로 증명해야 한다. 장의 끝에서는 이들을 모아
`listPriqueue : QueueSpec Priqueue`라는 값을 만든다. 거기서 필드가 하나라도 빠지거나 타입이 맞지 않으면 Lean이
오류를 낸다.

### 준비

`Selection` 장의 `select` 함수를 가져오되 최솟값 대신 최댓값을 고르게 바꾼 것이다.
-/

def select (i : Nat) : List Nat → Nat × List Nat
  | [] => (i,[])
  | h :: t =>
    if i ≥ h then
      let (j,tail) := select i t
      (j,h :: tail)
    else
      let (j,tail) := select h t
      (j,i :: tail)

#eval select 3 [1, 4, 1, 5, 9, 2, 6]
-- ==> (9, [1, 3, 1, 4, 5, 2, 6])

/-!
### 연습문제: 별 3개, 표준 (select_perm_and_friends)

`select_perm`은 `Selection` 장에서 작성한 `select_perm`의 증명에서 출발하라. 거기서는 결과를 등식
`select x l = (y,r)`로 나타냈지만 여기서는 사영 `.1`과 `.2`로 쓴다. `induction l generalizing i`로 시작한다.
-/

theorem select_perm (i : Nat) (l : List Nat) :
    (i :: l).Perm ((select i l).1 :: (select i l).2) := by sorry

/-!
`select_biggest_aux`는 `Selection`의 `select_fst_leq`에서 한 일을 고쳐서 증명하라.
-/

theorem select_biggest_aux (i j : Nat) (al bl : List Nat) :
    (∀ x ∈ bl, x ≤ j) → select i al = (j,bl) → i ≤ j := by sorry

/-!
`select_biggest`는 `select_smallest`의 증명을 고쳐서 증명하라. 나머지 변수를 일반화하면서 `al`에 대해
귀납법을 쓰고, `cons` 경우에는 `i ≥ a`인지에 따라 경우를 나눈다.
-/

theorem select_biggest (i j : Nat) (al bl : List Nat) :
    select i al = (j,bl) → ∀ x ∈ bl, x ≤ j := by sorry

/-!
### 프로그램
-/

abbrev Priqueue := List Nat
def empty : Priqueue := []
def insert (k : Nat) (p : Priqueue) := k :: p
def delete_max : Priqueue → Option (Nat × Priqueue)
  | [] => none
  | k :: ks => some (select k ks)
def merge (p q : Priqueue) := p ++ q

#eval delete_max (insert 5 (merge [3, 1, 4] [1, 9]))
-- ==> some (9, [3, 1, 4, 1, 5])

/-!
## 우선순위 큐에 관한 술어

### 표현 불변식

우선순위 큐를 정렬되지 않은 리스트로 구현하면 모든 리스트가 유효하므로 표현 불변식은 자명하다.
-/

def priq (_ : Priqueue) := True

/-!
추상화 관계도 간단하다.
-/

def Abs (p : Priqueue) (xs : List Nat) := p = xs

/-!
### 추상화 관계의 기본 성질 확인하기
-/

theorem can_relate (p : Priqueue) (_ : priq p) : ∃ xs, Abs p xs := ⟨p, rfl⟩

/-!
`Abs`가 "우선순위 큐 `p`에는 `al`의 원소들이 들어 있다"고 할 때 그 원소를 나열하는 순서는 자유롭다. 같은 `p`가
서로 다른 두 리스트 `al`, `bl`과 관계를 맺어도 된다. 단, 하나가 다른 하나의 순열이어야 한다.
-/

theorem abs_perm (p : Priqueue) (al bl : List Nat) (_ : priq p) (ha : Abs p al) (hb : Abs p bl) :
    al.Perm bl := by
  change p = al at ha
  change p = bl at hb
  subst al
  subst bl
  exact List.Perm.refl _

/-!
### 큐 연산의 성질

불변식이 언제나 `True`이므로 연산이 불변식을 보존한다는 증명은 `True.intro`다.
-/

theorem empty_priq : priq empty := True.intro
theorem empty_relate : Abs empty [] := rfl
theorem insert_priq (k : Nat) (p : Priqueue) (_ : priq p) : priq (insert k p) := True.intro
theorem insert_relate (p : Priqueue) (al : List Nat) (k : Nat) (_ : priq p) (h : Abs p al) :
    Abs (insert k p) (k :: al) := congrArg (List.cons k) h

theorem delete_max_Some_priq (p q : Priqueue) (k : Nat) :
    priq p → delete_max p = some (k,q) → priq q := fun _ _ => True.intro
theorem merge_priq (p q : Priqueue) : priq p → priq q → priq (merge p q) :=
  fun _ _ => True.intro

/-!
### 연습문제: 별 2개, 표준 (simple_priq_proofs)
-/

theorem delete_max_None_relate (p : Priqueue) : priq p → (Abs p [] ↔ delete_max p = none) := by sorry
theorem delete_max_Some_relate (p q : Priqueue) (k : Nat) (pl ql : List Nat) :
    priq p → Abs p pl → delete_max p = some (k,q) → Abs q ql →
    pl.Perm (k :: ql) ∧ ∀ x ∈ ql, x ≤ k := by sorry
theorem merge_relate (p q : Priqueue) (pl ql al : List Nat) :
    priq p → priq q → Abs p pl → Abs q ql → Abs (merge p q) al → al.Perm (pl ++ ql) := by sorry

/-!
### 하나로 모으기

마지막으로 리스트가 인터페이스를 구현함을 보이는 값을 만든다. 이 값은 그 안에 쓰인 정리만큼만 완성된 것이다. 위
연습문제를 모두 풀기 전에는 `#print axioms listPriqueue`의 결과에 `sorryAx`가 들어 있다.
-/

def listPriqueue : QueueSpec Priqueue where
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

end VFA.Priqueue
